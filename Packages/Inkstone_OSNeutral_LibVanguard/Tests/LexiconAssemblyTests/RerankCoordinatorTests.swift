// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Homa
import HomaSharedTestComponents
import Shared
import Testing

@testable import LexiconAssembly

// MARK: - RerankCoordinatorTests

@MainActor
struct RerankCoordinatorTests {
  // MARK: Internal

  @Test("Rapid schedules coalesce into one rerank")
  func debounceCoalesces() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: nil))
    let session = LXAssembly.RerankSession(backend: backend, prefs: makeEnabledPrefs())
    let coordinator = LXAssembly.RerankCoordinator(
      session: session,
      debounceNanoseconds: 20_000_000
    )
    let assembler = try makeAssembler()

    coordinator.schedule(assembler, context: "前文")
    coordinator.schedule(assembler, context: "前文")
    coordinator.schedule(assembler, context: "前文")
    try await waitUntil { coordinator.completedCount >= 1 }

    #expect(coordinator.scheduledCount == 3)
    #expect(coordinator.completedCount == 1)
    #expect(coordinator.staleDropCount == 0)
    #expect(await backend.runCount == 1)
    #expect(coordinator.lastOutcome == .applied(order: [1, 0]))
    #expect(assembler.assembledSentence.values.joined() == "丁甲乙丁")
  }

  @Test("Editing before the debounce expires drops the schedule")
  func staleScheduleDrops() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: nil))
    let session = LXAssembly.RerankSession(backend: backend, prefs: makeEnabledPrefs())
    let coordinator = LXAssembly.RerankCoordinator(
      session: session,
      debounceNanoseconds: 50_000_000
    )
    let assembler = try makeAssembler()

    coordinator.schedule(assembler, context: "")
    assembler.cursor = 1
    try await waitUntil { coordinator.staleDropCount >= 1 }

    #expect(coordinator.staleDropCount == 1)
    #expect(coordinator.completedCount == 0)
    #expect(await backend.runCount == 0)
    #expect(coordinator.lastOutcome == nil)
  }

  @Test("Disabled reranker completes without touching the backend")
  func disabledCompletesFailOpen() async throws {
    let backend = FakeRerankBackend(mode: .order([1, 0], confidence: nil))
    let session = LXAssembly.RerankSession(
      backend: backend,
      prefs: PrefMgr(store: InMemoryDefaultsStore())
    )
    let coordinator = LXAssembly.RerankCoordinator(
      session: session,
      debounceNanoseconds: 10_000_000
    )
    let assembler = try makeAssembler()

    coordinator.schedule(assembler, context: "")
    try await waitUntil { coordinator.completedCount >= 1 }

    #expect(coordinator.lastOutcome == .disabled)
    #expect(coordinator.completedCount == 1)
    #expect(await backend.runCount == 0)
  }

  @Test("Backend failure is surfaced as a fail-open outcome")
  func failureSurfacesWithoutThrowing() async throws {
    let backend = FakeRerankBackend(mode: .failure(.timeout))
    let session = LXAssembly.RerankSession(backend: backend, prefs: makeEnabledPrefs())
    let coordinator = LXAssembly.RerankCoordinator(
      session: session,
      debounceNanoseconds: 10_000_000
    )
    let assembler = try makeAssembler()
    let before = assembler.assembledSentence

    coordinator.schedule(assembler, context: "")
    try await waitUntil { coordinator.completedCount >= 1 }

    #expect(coordinator.lastOutcome == .failed(.timeout))
    #expect(assembler.assembledSentence == before)
  }

  // MARK: Private

  private func waitUntil(
    timeout: TimeInterval = 3,
    _ condition: @MainActor () -> Bool
  ) async throws {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition(), Date() < deadline {
      try await Task.sleep(nanoseconds: 5_000_000)
    }
  }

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
