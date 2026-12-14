// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

#if !os(Windows)
  import Foundation
  import Homa

  #if canImport(Security)
    import Security
  #endif

  // MARK: - LXAssembly.ProcessRerankBackend

  extension LXAssembly {
    /// 以 stdio JSON lines 與外部模型溝通。所有阻塞 I/O 都在專用佇列上，
    /// 不佔 `MainActor`；actor 本身負責序列化每一次 request。
    public actor ProcessRerankBackend: RerankBackend {
      // MARK: Lifecycle

      public init(
        manifestURL: URL,
        expectedLexiconCRC32: String?,
        requireSignature: Bool = true,
        timeout: TimeInterval = 0.1,
        warmupTimeout: TimeInterval = 2.0,
        maxConsecutiveFailures: Int = 3,
        executableValidator: (@Sendable (URL) throws -> ())? = nil
      ) throws {
        let manifest = try RerankManifest.load(from: manifestURL)
        let rootURL = manifestURL.deletingLastPathComponent()
        try manifest.validate(rootURL: rootURL, expectedLexiconCRC32: expectedLexiconCRC32)
        let entrypointURL = rootURL.appendingPathComponent(manifest.entrypoint)
        if requireSignature { try Self.verifyCodeSignature(entrypointURL) }
        if let executableValidator { try executableValidator(entrypointURL) }
        self.manifest = manifest
        self.rootURL = rootURL
        self.entrypointURL = entrypointURL
        self.timeout = timeout
        self.warmupTimeout = warmupTimeout
        self.maxConsecutiveFailures = max(1, maxConsecutiveFailures)
      }

      // MARK: Public

      public let manifest: RerankManifest

      public private(set) var isDisabled = false
      public private(set) var consecutiveFailureCount = 0
      public private(set) var isPrepared = false

      public func prepare() async throws {
        guard !isDisabled else { throw RerankBackendError.disabled }
        guard !isPrepared else { return }
        do {
          try startIfNeeded()
          isPrepared = true
        } catch {
          isPrepared = false
          throw error
        }
      }

      public func take(
        _ request: Homa.RerankRequest,
        generation: Int
      ) async throws
        -> RerankJob {
        guard isPrepared, !isDisabled else { throw RerankBackendError.notPrepared }
        guard request.candidates.count <= manifest.maxCandidates else {
          throw RerankBackendError.tooManyCandidates(
            max: manifest.maxCandidates,
            actual: request.candidates.count
          )
        }
        guard (manifest.minSyllables ... manifest.maxSyllables).contains(request.readingChain.count)
        else {
          throw RerankBackendError.syllableCountOutOfRange(
            min: manifest.minSyllables,
            max: manifest.maxSyllables,
            actual: request.readingChain.count
          )
        }
        let context = String(request.context.prefix(manifest.contextRunes))
        let truncated = Homa.RerankRequest(
          context: context,
          readingChain: request.readingChain,
          candidates: request.candidates
        )
        return RerankJob(request: truncated, generation: generation)
      }

      public func run(_ job: RerankJob) async throws -> RerankResult {
        guard isPrepared, !isDisabled else { throw RerankBackendError.notPrepared }
        do {
          try startIfNeeded()
          let payload = try JSONEncoder.rerankEncoder.encode(
            WireRequest(
              generation: job.generation,
              context: job.request.context,
              readingChain: job.request.readingChain,
              candidates: job.request.candidates.map {
                WireCandidate(text: $0.text, score: $0.score, readingKeys: $0.readingKeys)
              }
            )
          )
          let data = try transact(payload, timeout: timeout)
          guard let response = try? JSONDecoder().decode(WireResponse.self, from: data) else {
            throw RerankBackendError.invalidOutput
          }
          guard let generation = response.generation, let order = response.order else {
            throw RerankBackendError.invalidOutput
          }
          guard generation == job.generation else {
            throw RerankBackendError.generationMismatch(
              expected: job.generation,
              actual: generation
            )
          }
          let decision = try job.request.validatedDecision(
            Homa.RerankDecision(order: order, confidence: response.confidence)
          )
          consecutiveFailureCount = 0
          return RerankResult(
            generation: generation,
            order: decision.order,
            confidence: decision.confidence
          )
        } catch {
          recordFailure()
          throw error
        }
      }

      public func apply(_ result: RerankResult, to job: RerankJob) async throws -> [Int] {
        guard !isDisabled else { throw RerankBackendError.disabled }
        guard result.generation == job.generation else {
          throw RerankBackendError.generationMismatch(
            expected: job.generation,
            actual: result.generation
          )
        }
        return try job.request.validatedDecision(
          Homa.RerankDecision(order: result.order, confidence: result.confidence)
        ).order
      }

      public func cancel() async {
        terminate()
        isPrepared = false
      }

      public func free() async {
        await cancel()
      }

      // MARK: Private

      private struct WireRequest: Codable {
        var command = "rerank"
        let generation: Int
        let context: String
        let readingChain: [String]
        let candidates: [WireCandidate]
      }

      private struct WireCandidate: Codable {
        let text: String
        let score: Double
        /// 逐 gram 的讀音鍵；保留音節邊界，避免模型只看到攤平後的鏈。
        let readingKeys: [[String]]
      }

      private struct WireResponse: Codable {
        let generation: Int?
        let order: [Int]?
        let confidence: [Double]?
      }

      private struct PingRequest: Codable {
        var command = "ping"
      }

      private final class IOBox: @unchecked Sendable {
        var result: Result<Data, Error>?
      }

      private let rootURL: URL
      private let entrypointURL: URL
      private let timeout: TimeInterval
      private let warmupTimeout: TimeInterval
      private let maxConsecutiveFailures: Int
      private let ioQueue = DispatchQueue(label: "org.inkstone.rerank.process.io")
      private var process: Process?
      private var inputHandle: FileHandle?
      private var outputHandle: FileHandle?

      private static func verifyCodeSignature(_ url: URL) throws {
        #if canImport(Security)
          var code: SecStaticCode?
          let createStatus = SecStaticCodeCreateWithPath(url as CFURL, [], &code)
          guard createStatus == errSecSuccess, let code else {
            throw RerankBackendError.signatureInvalid
          }
          let checkStatus = SecStaticCodeCheckValidity(code, [], nil)
          guard checkStatus == errSecSuccess else {
            throw RerankBackendError.signatureInvalid
          }
        #else
          throw RerankBackendError.signatureInvalid
        #endif
      }

      private func startIfNeeded() throws {
        guard !isDisabled else { throw RerankBackendError.disabled }
        if let process, process.isRunning { return }
        terminate()

        let process = Process()
        process.executableURL = entrypointURL
        process.currentDirectoryURL = rootURL
        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = FileHandle.nullDevice
        do {
          try process.run()
        } catch {
          consecutiveFailureCount += 1
          if consecutiveFailureCount >= maxConsecutiveFailures { isDisabled = true }
          throw RerankBackendError.processFailedToStart
        }
        self.process = process
        inputHandle = stdinPipe.fileHandleForWriting
        outputHandle = stdoutPipe.fileHandleForReading

        do {
          let ping = try JSONEncoder().encode(PingRequest())
          let data = try transact(ping, timeout: warmupTimeout)
          guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                object["ready"] as? Bool == true
          else { throw RerankBackendError.invalidOutput }
        } catch {
          terminate()
          consecutiveFailureCount += 1
          if consecutiveFailureCount >= maxConsecutiveFailures { isDisabled = true }
          throw error
        }
      }

      private func terminate() {
        inputHandle?.closeFile()
        outputHandle?.closeFile()
        if let process, process.isRunning { process.terminate() }
        inputHandle = nil
        outputHandle = nil
        process = nil
      }

      private func recordFailure() {
        consecutiveFailureCount += 1
        terminate()
        if consecutiveFailureCount >= maxConsecutiveFailures { isDisabled = true; isPrepared = false }
      }

      private func transact(_ payload: Data, timeout: TimeInterval) throws -> Data {
        guard let inputHandle, let outputHandle else {
          throw RerankBackendError.processFailedToStart
        }
        let box = IOBox()
        let semaphore = DispatchSemaphore(value: 0)
        ioQueue.async {
          do {
            try inputHandle.write(contentsOf: payload + Data([0x0A]))
            var data = Data()
            while true {
              guard let chunk = try outputHandle.read(upToCount: 1), !chunk.isEmpty else {
                throw RerankBackendError.processExited
              }
              if chunk.first == 0x0A { break }
              data.append(chunk)
              if data.count > 1_048_576 { throw RerankBackendError.invalidOutput }
            }
            box.result = .success(data)
          } catch {
            box.result = .failure(error)
          }
          semaphore.signal()
        }
        if semaphore.wait(timeout: .now() + timeout) == .timedOut {
          terminate()
          throw RerankBackendError.timeout
        }
        guard let result = box.result else { throw RerankBackendError.invalidOutput }
        return try result.get()
      }
    }
  }

  extension JSONEncoder {
    fileprivate nonisolated static var rerankEncoder: JSONEncoder {
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.sortedKeys]
      return encoder
    }
  }
#endif
