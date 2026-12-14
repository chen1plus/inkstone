// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Homa
import SwiftExtension

extension LXAssembly {
  /// 外部 reranker 的能力宣告。沒有這份 manifest 就不載入模型。
  public nonisolated struct RerankManifest: Codable, Hashable, Sendable {
    // MARK: Lifecycle

    public init(
      schema: String,
      weight: Double,
      margin: Double,
      tau: Double,
      contextRunes: Int,
      maxCandidates: Int,
      minSyllables: Int,
      maxSyllables: Int,
      scoreBase: String,
      lexiconCRC32: String,
      identifier: String,
      entrypoint: String,
      model: String,
      modelCRC32: String,
      modelVersion: String
    ) {
      self.schema = schema
      self.weight = weight
      self.margin = margin
      self.tau = tau
      self.contextRunes = contextRunes
      self.maxCandidates = maxCandidates
      self.minSyllables = minSyllables
      self.maxSyllables = maxSyllables
      self.scoreBase = scoreBase
      self.lexiconCRC32 = lexiconCRC32
      self.identifier = identifier
      self.entrypoint = entrypoint
      self.model = model
      self.modelCRC32 = modelCRC32
      self.modelVersion = modelVersion
    }

    // MARK: Public

    public static let schemaName = "inkstone-rerank-v1"

    public let schema: String
    public let weight: Double
    public let margin: Double
    public let tau: Double
    public let contextRunes: Int
    public let maxCandidates: Int
    public let minSyllables: Int
    public let maxSyllables: Int
    public let scoreBase: String
    public let lexiconCRC32: String
    public let identifier: String
    public let entrypoint: String
    public let model: String
    public let modelCRC32: String
    public let modelVersion: String

    public var lnBase: Double? {
      switch scoreBase.lowercased() {
      case "log10": log(10.0)
      case "e", "ln": 1.0
      case "log2": log(2.0)
      default: nil
      }
    }

    public var effectiveWeight: Double? {
      guard let lnBase else { return nil }
      return weight * (log(10.0) / lnBase)
    }

    public static func load(from url: URL) throws -> Self {
      let data = try Data(contentsOf: url)
      do {
        return try JSONDecoder().decode(Self.self, from: data)
      } catch {
        throw RerankManifestError.malformedJSON
      }
    }

    public static func crc32(of url: URL) throws -> String {
      let data = try Data(contentsOf: url)
      return String(format: "%08x", CRC32.checksum(data: data))
    }

    /// 驗證 manifest 與實際檔案；`rootURL` 是 manifest 所在資料夾。
    public func validate(rootURL: URL, expectedLexiconCRC32: String?) throws {
      guard schema == Self.schemaName else {
        throw RerankManifestError.unsupportedSchema(schema)
      }
      guard weight.isFinite, weight > 0 else { throw RerankManifestError.invalidWeight }
      guard margin.isFinite, margin >= 0 else { throw RerankManifestError.invalidMargin }
      guard tau.isFinite, tau >= 0 else { throw RerankManifestError.invalidTau }
      guard (1 ... 256).contains(contextRunes) else {
        throw RerankManifestError.invalidContextRunes
      }
      guard (1 ... 16).contains(maxCandidates) else {
        throw RerankManifestError.invalidMaxCandidates
      }
      guard minSyllables >= 1, maxSyllables >= minSyllables, maxSyllables <= 64 else {
        throw RerankManifestError.invalidSyllableRange
      }
      guard lnBase != nil else { throw RerankManifestError.unsupportedScoreBase(scoreBase) }
      guard !identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw RerankManifestError.invalidIdentifier
      }
      guard !modelVersion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw RerankManifestError.invalidModelVersion
      }
      guard !modelCRC32.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw RerankManifestError.invalidModelCRC
      }
      if let expectedLexiconCRC32 {
        let expected = expectedLexiconCRC32.lowercased()
        let actual = lexiconCRC32.lowercased()
        guard expected == actual else {
          throw RerankManifestError.lexiconMismatch(expected: expected, actual: actual)
        }
      }

      let entrypointURL = rootURL.appendingPathComponent(entrypoint)
      let modelURL = rootURL.appendingPathComponent(model)
      guard FileManager.default.isExecutableFile(atPath: entrypointURL.path) else {
        throw RerankManifestError.entrypointNotExecutable(entrypoint)
      }
      guard FileManager.default.fileExists(atPath: modelURL.path) else {
        throw RerankManifestError.modelNotFound(model)
      }
      let actualCRC = try Self.crc32(of: modelURL)
      guard actualCRC.lowercased() == modelCRC32.lowercased() else {
        throw RerankManifestError.modelCRCMismatch(
          expected: modelCRC32.lowercased(),
          actual: actualCRC.lowercased()
        )
      }
    }

    // MARK: Private

    private enum CodingKeys: String, CodingKey {
      case schema
      case weight
      case margin
      case tau
      case contextRunes = "context_runes"
      case maxCandidates = "max_candidates"
      case minSyllables = "min_syllables"
      case maxSyllables = "max_syllables"
      case scoreBase = "score_base"
      case lexiconCRC32 = "lexicon_crc32"
      case identifier
      case entrypoint
      case model
      case modelCRC32 = "model_crc32"
      case modelVersion = "model_version"
    }
  }

  public nonisolated enum RerankManifestError: Error, Equatable, Sendable {
    case malformedJSON
    case unsupportedSchema(String)
    case invalidWeight
    case invalidMargin
    case invalidTau
    case invalidContextRunes
    case invalidMaxCandidates
    case invalidSyllableRange
    case unsupportedScoreBase(String)
    case invalidIdentifier
    case invalidModelVersion
    case invalidModelCRC
    case lexiconMismatch(expected: String, actual: String)
    case entrypointNotExecutable(String)
    case modelNotFound(String)
    case modelCRCMismatch(expected: String, actual: String)
  }
}
