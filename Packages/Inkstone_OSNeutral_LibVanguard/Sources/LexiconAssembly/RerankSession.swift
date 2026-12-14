// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Homa
import Shared

extension LXAssembly {
  /// 一次 rerank 的結果。呼叫端不需要處理錯誤：所有失敗都已收斂成 `failed`。
  public enum RerankOutcome: Equatable, Sendable {
    /// 偏好關閉；沒有建立 backend，也沒有讀取候選。
    case disabled
    /// 沒有 eligible 的窗內 unigram 路徑，或候選不足。
    case noEligibleCandidates
    /// 已套用；`order` 是模型回傳並通過驗證的完整排列。
    case applied(order: [Int])
    /// 模型有回排序，但信心差未達 `tau`，因此不改組字。
    case skippedLowConfidence(margin: Double?)
    /// 任何一步失敗；組字器維持原狀。
    case failed(RerankFailure)
  }

  public enum RerankFailure: Equatable, Sendable {
    case unavailable
    case notPrepared
    case timeout
    case invalidOutput
    case staleGeneration
    case rejected
    case other(String)
  }

  /// 把「取候選 → 模型排序 → apply」串成一條；`isEnabled` 預設 false。
  ///
  /// backend 採惰性建立：偏好關閉時不呼叫 factory、不載入模型、不啟動子行程。
  /// 第一次啟用後的 rerank 才 `prepare`，且只 prepare 一次；`free` 會清掉整個 backend。
  /// 任何一步失敗都不改組字器，並回傳 `RerankOutcome.failed`。
  @MainActor
  public final class RerankSession {
    // MARK: Lifecycle

    public init(
      backendFactory: @escaping BackendFactory,
      prefs: any PrefMgrProtocol = PrefMgr.sharedSansDidSetOps
    ) {
      self.backendFactory = backendFactory
      self.prefs = prefs
    }

    public convenience init(
      backend: RerankBackend,
      prefs: any PrefMgrProtocol = PrefMgr.sharedSansDidSetOps
    ) {
      self.init(backendFactory: { backend }, prefs: prefs)
    }

    // MARK: Public

    public typealias BackendFactory = @Sendable () throws -> RerankBackend

    /// 已建立的 backend；未啟用或尚未 rerank 時為 `nil`。
    public private(set) var backend: RerankBackend?

    /// 直接對位 `UserDef.UseExternalReranker`；預設關。
    public var isEnabled: Bool {
      get { prefs.useExternalReranker }
      set { prefs.useExternalReranker = newValue }
    }

    public var isPrepared: Bool { backend != nil }

    /// 回傳本次是否真的改動了組字，以及沒有改動的原因。
    ///
    /// - Parameter tau: 信心差門檻；`<= 0` 代表不設門檻。信心分數的尺度由模型定義。
    @discardableResult
    public func rerank(
      _ assembler: Homa.Assembler,
      context: String,
      tau: Double = 0
    ) async
      -> RerankOutcome {
      guard isEnabled else { return .disabled }
      guard let candidates = assembler.eligibleRerankCandidates(), !candidates.isEmpty else {
        return .noEligibleCandidates
      }
      let generation = assembler.rerankGeneration
      do {
        guard let backend = try await preparedBackend() else { return .disabled }
        let request = Homa.RerankRequest(
          context: context,
          readingChain: candidates[0].readingKeys.flatMap(\.self),
          candidates: candidates
        )
        let job = try await backend.take(request, generation: generation)
        let result = try await backend.run(job)
        let order = try await backend.apply(result, to: job)
        let decision = try request.validatedDecision(
          Homa.RerankDecision(order: order, confidence: result.confidence)
        )
        guard decision.shouldApply(tau: tau) else {
          return .skippedLowConfidence(margin: decision.margin)
        }
        guard let first = decision.order.first else { return .failed(.invalidOutput) }
        _ = try assembler.apply(path: candidates[first], generation: generation)
        return .applied(order: decision.order)
      } catch {
        return .failed(Self.failure(for: error))
      }
    }

    public func free() async {
      guard let backend else { return }
      await backend.free()
      self.backend = nil
    }

    // MARK: Private

    private let backendFactory: BackendFactory
    private var prefs: any PrefMgrProtocol

    private static func failure(for error: Error) -> RerankFailure {
      if let error = error as? RerankBackendError {
        return switch error {
        case .notPrepared: .notPrepared
        case .disabled: .unavailable
        case .timeout: .timeout
        case .generationMismatch: .staleGeneration
        case .invalidOutput, .syllableCountOutOfRange, .tooManyCandidates: .invalidOutput
        case .processExited, .processFailedToStart, .signatureInvalid: .unavailable
        }
      }
      if let error = error as? Homa.RerankValidationError {
        _ = error
        return .rejected
      }
      if let error = error as? Homa.RerankApplyError {
        return switch error {
        case .staleGeneration: .staleGeneration
        case .candidateNotInWindow, .ineligiblePath: .rejected
        }
      }
      return .other(String(describing: error))
    }

    private func preparedBackend() async throws -> RerankBackend? {
      if let backend { return backend }
      let resolved = try backendFactory()
      try await resolved.prepare()
      backend = resolved
      return resolved
    }
  }
}
