// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import HomaSharedTestComponents
import Testing

@testable import Homa

// MARK: - HomaTestsRoot.HomaTests_RerankContract

extension HomaTestsRoot {
  /// P398：窗內 unigram 的 eligibility 與 `[Int]` 四驗。
  struct HomaTests_RerankContract: HomaTestSuite {
    // MARK: Internal

    @Test("eligible filter keeps only unigram paths")
    func testEligibleFilter() throws {
      let assembler = try makeAssembler(rawData: """
      ㄐㄧㄚˇ 甲 -1
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -1
      """)
      assembler.assemble()
      let paths = try #require(assembler.eligibleRerankCandidates(limit: 8))
      #expect(!paths.isEmpty)
      #expect(paths.allSatisfy(assembler.isEligibleForRerank))
      #expect(paths.first?.text == assembler.assembledSentence.map(\.value).joined())
    }

    @Test("eligible filter drops n-gram paths while keeping the unigram baseline")
    func testEligibleFilterExcludesNgramPath() throws {
      let assembler = try makeAssembler(rawData: """
      ㄐㄧㄚˇ 甲 -1
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -1
      ㄧˇ-ㄅㄧㄥˇ 乙丁 -10
      ㄧˇ-ㄅㄧㄥˇ 乙丁 -5 甲
      """)
      assembler.assemble()
      let paths = try #require(assembler.eligibleRerankCandidates(limit: 8))
      #expect(paths.count == 1)
      #expect(paths.first?.text == "甲乙丙")
      #expect(paths.allSatisfy(assembler.isEligibleForRerank))
    }

    @Test("n-gram path is not eligible")
    func testNgramPathIsNotEligible() throws {
      let assembler = try makeAssembler(rawData: """
      ㄐㄧㄚˇ 甲 -1
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -3
      ㄅㄧㄥˇ 丙 -0.5 乙 甲
      """)
      assembler.assemble()
      let baseline = try #require(assembler.nBest(limit: 1).first)
      #expect(!assembler.isEligibleForRerank(baseline))
      #expect(assembler.eligibleRerankCandidates(limit: 8) == nil)
    }

    @Test("baseline not eligible skips the whole rerank")
    func testBaselineNotEligibleSkips() throws {
      let assembler = try makeAssembler(rawData: """
      ㄐㄧㄚˇ 甲 -1
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -3
      ㄅㄧㄥˇ 丙 -0.5 乙 甲
      """)
      assembler.assemble()
      #expect(assembler.eligibleRerankCandidates() == nil)
    }

    @Test("eligible filter is observationally pure")
    func testFilterPurity() throws {
      let assembler = try makeAssembler(rawData: """
      ㄐㄧㄚˇ 甲 -1
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -1
      """)
      let sentence = assembler.assemble()
      let score = assembler.mostRecentPathScore
      let selected = selectedOrders(of: assembler)
      _ = assembler.eligibleRerankCandidates(limit: 8)
      #expect(assembler.assembledSentence == sentence)
      #expect(assembler.mostRecentPathScore == score)
      #expect(selectedOrders(of: assembler) == selected)
    }

    @Test("validated order accepts a permutation and rejects the four failures")
    func testValidatedOrder() throws {
      let request = makeRequest(candidateCount: 3)
      #expect(try request.validatedOrder([2, 0, 1]) == [2, 0, 1])

      do {
        _ = try request.validatedOrder([0, 1])
        Issue.record("count mismatch should throw")
      } catch let error as Homa.RerankValidationError {
        #expect(error == .countMismatch(expected: 3, actual: 2))
      }

      do {
        _ = try request.validatedOrder([0, 1, 3])
        Issue.record("out of range should throw")
      } catch let error as Homa.RerankValidationError {
        #expect(error == .indexOutOfRange(3))
      }

      do {
        _ = try request.validatedOrder([0, 0, 1])
        Issue.record("duplicate should throw")
      } catch let error as Homa.RerankValidationError {
        #expect(error == .duplicateIndex(0))
      }
    }

    @Test("Decision derives margin and applies the tau gate")
    func testDecisionGate() {
      let decision = Homa.RerankDecision(order: [1, 0], confidence: [0.2, 0.9])
      #expect(decision.rankedConfidence == [0.9, 0.2])
      #expect(abs((decision.margin ?? 0) - 0.7) < 1e-9)
      #expect(decision.shouldApply(tau: 0.5))
      #expect(!decision.shouldApply(tau: 0.8))
      #expect(Homa.RerankDecision(order: [0, 1]).shouldApply(tau: 5))
    }

    @Test("Validated decision rejects bad confidence")
    func testValidatedDecisionRejectsConfidence() throws {
      let assembler = try makeAssembler(rawData: """
      ㄉㄧㄥ 丁 -1
      ㄐㄧㄚˇ 甲 -1
      ㄐㄧㄚˇ 甲 -1 丁
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -1
      ㄅㄧㄥˇ 丁 -2
      """)
      let request = Homa.RerankRequest(
        context: "",
        readingChain: ["ㄉㄧㄥ", "ㄐㄧㄚˇ", "ㄧˇ", "ㄅㄧㄥˇ"],
        candidates: assembler.nBest(limit: 8)
      )
      #expect(throws: Homa.RerankValidationError.confidenceCountMismatch(expected: 2, actual: 1)) {
        try request.validatedDecision(Homa.RerankDecision(order: [1, 0], confidence: [0.5]))
      }
      #expect(throws: Homa.RerankValidationError.nonFiniteConfidence) {
        try request.validatedDecision(
          Homa.RerankDecision(order: [1, 0], confidence: [.nan, 0.5])
        )
      }
    }

    @Test("Default decide wraps rank without confidence")
    func testDefaultDecide() throws {
      let assembler = try makeAssembler(rawData: """
      ㄉㄧㄥ 丁 -1
      ㄐㄧㄚˇ 甲 -1
      ㄐㄧㄚˇ 甲 -1 丁
      ㄧˇ 乙 -1
      ㄅㄧㄥˇ 丙 -1
      ㄅㄧㄥˇ 丁 -2
      """)
      let request = Homa.RerankRequest(
        context: "",
        readingChain: ["ㄉㄧㄥ", "ㄐㄧㄚˇ", "ㄧˇ", "ㄅㄧㄥˇ"],
        candidates: assembler.nBest(limit: 8)
      )
      let decision = try RankOnlyReranker().decide(request)
      #expect(decision.order == [1, 0])
      #expect(decision.confidence == nil)
      #expect(decision.margin == nil)
    }

    // MARK: Private

    private func makeRequest(candidateCount: Int) -> Homa.RerankRequest {
      let candidates = (0 ..< candidateCount).map { _ in
        Homa.CandidatePath(steps: [], grams: [], score: 0)
      }
      return Homa.RerankRequest(context: "", readingChain: [], candidates: candidates)
    }

    private func makeAssembler(rawData: String) throws -> Homa.Assembler {
      let mockLX = TestLX(rawData: rawData)
      let assembler = Homa.Assembler(gramQuerier: { mockLX.queryGrams($0) })
      var inserted = Set<String>()
      for line in rawData.split(separator: "\n") {
        guard let reading = line.split(separator: " ").first else { continue }
        for key in reading.split(separator: "-").map(String.init) where inserted.insert(key).inserted {
          try assembler.insertKey(key)
        }
      }
      return assembler
    }

    private func selectedOrders(of assembler: Homa.Assembler) -> [String: Int] {
      var result = [String: Int]()
      for (position, segment) in assembler.config.segments.enumerated() {
        for (segLength, node) in segment {
          result["\(position)-\(segLength)"] = node.currentGramIndex
        }
      }
      return result
    }
  }
}

// MARK: - RankOnlyReranker

private final class RankOnlyReranker: Homa.Reranker {
  func rank(_ request: Homa.RerankRequest) throws -> [Int] {
    Array(request.candidates.indices.reversed())
  }
}
