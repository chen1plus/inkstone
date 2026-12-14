// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Homa
import HomaSharedTestComponents
import Shared
import Testing

@testable import LexiconAssembly

// MARK: - RerankSessionTests

struct RerankSessionTests {
  // MARK: Internal

  @Test("Disabled session never calls the lazy backend factory")
  func disabledIsLazy() async throws {
    let counter = Counter()
    let prefs = PrefMgr(store: InMemoryDefaultsStore())
    let session = LXAssembly.RerankSession(
      backendFactory: {
        counter.increment()
        return FakeRerankBackend(mode: .order([1, 0], confidence: nil))
      },
      prefs: prefs
    )
    let assembler = try makeAssembler()

    let outcome = await session.rerank(assembler, context: "")

    #expect(outcome == .disabled)
    #expect(counter.value == 0)
    #expect(session.backend == nil)
    #expect(assembler.assembledSentence.values.joined() == "丁甲乙丙")
  }

  @Test("First enabled rerank prepares once and applies the model order")
  func preparesOnceAndApplies() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: nil))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let paths = assembler.nBest(limit: 8)
    try #require(paths.count >= 2)
    #expect(paths[1].text == "丁甲乙丁")

    let first = await session.rerank(assembler, context: "前文")
    #expect(first == .applied(order: [1, 0]))
    #expect(assembler.assembledSentence.values.joined() == "丁甲乙丁")
    #expect(await backend.prepareCount == 1)

    let second = await session.rerank(assembler, context: "前文")
    #expect(second == .applied(order: [1, 0]))
    #expect(await backend.prepareCount == 1)
  }

  @Test("Low confidence is skipped and leaves the sentence untouched")
  func lowConfidenceSkips() async throws {
    // confidence 以候選原始索引對位：候選 0 較高，模型卻把候選 1 排前 ⇒ 差值為負。
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: [0.9, 0.1]))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let before = assembler.assembledSentence

    let outcome = await session.rerank(assembler, context: "", tau: 0.5)

    guard case let .skippedLowConfidence(margin) = outcome else {
      Issue.record("expected skippedLowConfidence, got \(outcome)")
      return
    }
    #expect(abs((margin ?? 0) - -0.8) < 1e-9)
    #expect(assembler.assembledSentence == before)
  }

  @Test("Confidence above tau is applied")
  func highConfidenceApplies() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: [0.1, 0.9]))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()

    let outcome = await session.rerank(assembler, context: "", tau: 0.5)

    #expect(outcome == .applied(order: [1, 0]))
    #expect(assembler.assembledSentence.values.joined() == "丁甲乙丁")
  }

  @Test("Backend timeout fails open")
  func timeoutFailsOpen() async throws {
    let backend = FakeRerankBackend(mode: .failure(.timeout))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let before = assembler.assembledSentence

    let outcome = await session.rerank(assembler, context: "")

    #expect(outcome == .failed(.timeout))
    #expect(assembler.assembledSentence == before)
  }

  @Test("Malformed confidence is rejected without changing the sentence")
  func malformedConfidenceRejected() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: [0.5]))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let before = assembler.assembledSentence

    let outcome = await session.rerank(assembler, context: "")

    #expect(outcome == .failed(.rejected))
    #expect(assembler.assembledSentence == before)
  }

  @Test("No eligible candidates short-circuits before preparing")
  func noEligibleShortCircuits() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: nil))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = Homa.Assembler(gramQuerier: { _ in [] })

    let outcome = await session.rerank(assembler, context: "")

    #expect(outcome == .noEligibleCandidates)
    #expect(await backend.prepareCount == 0)
  }

  // MARK: Private

  private func makeEnabledPrefs() -> PrefMgr {
    let prefs = PrefMgr(store: InMemoryDefaultsStore())
    prefs.useExternalReranker = true
    return prefs
  }

  private func makeAssembler() throws -> Homa.Assembler {
    let mockLX = TestLX(rawData: """
    ㄉㄧㄥ 丁 -1
    ㄐㄧㄚˇ 甲 -1
    ㄐㄧㄚˇ 甲 -1 丁
    ㄧˇ 乙 -1
    ㄅㄧㄥˇ 丙 -1
    ㄅㄧㄥˇ 丁 -2
    ㄅㄧㄥˇ 戊 -3
    """)
    let assembler = Homa.Assembler(gramQuerier: { mockLX.queryGrams($0) })
    try ["ㄉㄧㄥ", "ㄐㄧㄚˇ", "ㄧˇ", "ㄅㄧㄥˇ"].forEach { try assembler.insertKey($0) }
    return assembler
  }
}

// MARK: - FakeRerankBackend

actor FakeRerankBackend: LXAssembly.RerankBackend {
  // MARK: Lifecycle

  init(mode: Mode) {
    self.mode = mode
  }

  // MARK: Internal

  enum Mode: Sendable {
    case order([Int], confidence: [Double]?)
    case failure(LXAssembly.RerankBackendError)
  }

  private(set) var prepareCount = 0
  private(set) var runCount = 0

  func prepare() async throws {
    prepareCount += 1
  }

  func take(_ request: Homa.RerankRequest, generation: Int) async throws -> LXAssembly.RerankJob {
    LXAssembly.RerankJob(request: request, generation: generation)
  }

  func run(_ job: LXAssembly.RerankJob) async throws -> LXAssembly.RerankResult {
    runCount += 1
    switch mode {
    case let .failure(error): throw error
    case let .order(order, confidence):
      return LXAssembly.RerankResult(
        generation: job.generation,
        order: order,
        confidence: confidence
      )
    }
  }

  func apply(_ result: LXAssembly.RerankResult, to job: LXAssembly.RerankJob) async throws -> [Int] {
    try job.request.validatedOrder(result.order)
  }

  func cancel() async {}
  func free() async {}

  // MARK: Private

  private let mode: Mode
}

// MARK: - Counter

private final class Counter: @unchecked Sendable {
  // MARK: Internal

  nonisolated let lock = NSLock()

  nonisolated var value: Int {
    lock.lock()
    defer { lock.unlock() }
    return storage
  }

  nonisolated func increment() {
    lock.lock()
    defer { lock.unlock() }
    storage += 1
  }

  // MARK: Private

  nonisolated(unsafe) private var storage = 0
}
