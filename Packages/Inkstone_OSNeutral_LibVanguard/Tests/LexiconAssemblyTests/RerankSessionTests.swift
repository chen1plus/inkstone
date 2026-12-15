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
  func disabledIsLazy() throws {
    let counter = Counter()
    let prefs = PrefMgr(store: InMemoryDefaultsStore())
    let session = LXAssembly.RerankSession(
      backendFactory: {
        counter.increment()
        return FakeRerankBackend(mode: .selected(1))
      },
      prefs: prefs
    )
    let assembler = try makeAssembler()

    let outcome = session.rerank(assembler, context: "")

    #expect(outcome == .disabled)
    #expect(counter.value == 0)
    #expect(session.backend == nil)
    #expect(assembler.assembledSentence.values.joined() == "丁甲乙丙")
  }

  @Test("First enabled rerank prepares once and applies the model order")
  func preparesOnceAndApplies() throws {
    let backend = FakeRerankBackend(mode: .selected(1))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let paths = assembler.nBest(limit: 8)
    try #require(paths.count >= 2)
    #expect(paths[1].text == "丁甲乙丁")

    let first = session.rerank(assembler, context: "前文")
    #expect(first == .applied(selected: 1))
    #expect(assembler.assembledSentence.values.joined() == "丁甲乙丁")
    #expect(backend.prepareCount == 1)

    let second = session.rerank(assembler, context: "前文")
    #expect(second == .applied(selected: 1))
    #expect(backend.prepareCount == 1)
  }

  @Test("Selection zero keeps the baseline path")
  func zeroKeepsBaseline() throws {
    let backend = FakeRerankBackend(mode: .selected(0))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    assembler.assemble()
    let before = assembler.assembledSentence

    let outcome = session.rerank(assembler, context: "")

    #expect(outcome == .applied(selected: 0))
    #expect(assembler.assembledSentence == before)
  }

  @Test("Out-of-range selection is rejected without changing the sentence")
  func outOfRangeSelectionRejected() throws {
    let backend = FakeRerankBackend(mode: .selected(99))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let before = assembler.assembledSentence

    let outcome = session.rerank(assembler, context: "")

    #expect(outcome == .failed(.rejected))
    #expect(assembler.assembledSentence == before)
  }

  @Test("Backend timeout fails open")
  func timeoutFailsOpen() throws {
    let backend = FakeRerankBackend(mode: .failure(.timeout))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = try makeAssembler()
    let before = assembler.assembledSentence

    let outcome = session.rerank(assembler, context: "")

    #expect(outcome == .failed(.timeout))
    #expect(assembler.assembledSentence == before)
  }

  @Test("No eligible candidates short-circuits before preparing")
  func noEligibleShortCircuits() throws {
    let backend = FakeRerankBackend(mode: .selected(1))
    let prefs = makeEnabledPrefs()
    let session = LXAssembly.RerankSession(backend: backend, prefs: prefs)
    let assembler = Homa.Assembler(gramQuerier: { _ in [] })

    let outcome = session.rerank(assembler, context: "")

    #expect(outcome == .noEligibleCandidates)
    #expect(backend.prepareCount == 0)
  }

  @Test("Per-client disabled list gates enablement")
  func perClientGate() {
    let prefs = makeEnabledPrefs()
    prefs.externalRerankerDisabledClients = ["com.example.disabled"]
    let session = LXAssembly.RerankSession(
      backend: FakeRerankBackend(mode: .selected(1)),
      prefs: prefs
    )
    #expect(!session.isEnabled(forClientBundleIdentifier: "com.example.disabled"))
    #expect(session.isEnabled(forClientBundleIdentifier: "com.example.other"))
    #expect(session.isEnabled(forClientBundleIdentifier: nil))
    session.isEnabled = false
    #expect(!session.isEnabled(forClientBundleIdentifier: "com.example.other"))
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

final class FakeRerankBackend: LXAssembly.RerankBackend, @unchecked Sendable {
  // MARK: Lifecycle

  nonisolated init(mode: Mode) {
    self.mode = mode
  }

  // MARK: Internal

  enum Mode: Sendable {
    case selected(Int)
    case failure(LXAssembly.RerankBackendError)
  }

  nonisolated var prepareCount: Int {
    lock.lock()
    defer { lock.unlock() }
    return prepareCountStorage
  }

  nonisolated var runCount: Int {
    lock.lock()
    defer { lock.unlock() }
    return runCountStorage
  }

  nonisolated func prepare() throws {
    lock.lock()
    defer { lock.unlock() }
    prepareCountStorage += 1
  }

  nonisolated func take(
    _ request: Homa.RerankRequest,
    generation: Int
  ) throws
    -> LXAssembly.RerankJob {
    LXAssembly.RerankJob(request: request, generation: generation)
  }

  nonisolated func run(_ job: LXAssembly.RerankJob) throws -> LXAssembly.RerankResult {
    lock.lock()
    defer { lock.unlock() }
    runCountStorage += 1
    switch mode {
    case let .failure(error): throw error
    case let .selected(selected):
      return LXAssembly.RerankResult(
        generation: job.generation,
        selected: selected
      )
    }
  }

  nonisolated func apply(
    _ result: LXAssembly.RerankResult,
    to job: LXAssembly.RerankJob
  ) throws
    -> Int {
    try job.request.validatedSelection(result.selected)
  }

  nonisolated func cancel() {}
  nonisolated func free() {}

  // MARK: Private

  nonisolated private let mode: Mode
  private let lock = NSLock()
  nonisolated(unsafe) private var prepareCountStorage = 0
  nonisolated(unsafe) private var runCountStorage = 0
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
