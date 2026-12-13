// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Homa

extension LXAssembly {
  /// 一次 rerank 的唯讀快照；`run` 不得改動 `request` 或任何組字器狀態。
  public nonisolated struct RerankJob: Sendable {
    // MARK: Lifecycle

    public init(request: Homa.RerankRequest, generation: Int) {
      self.request = request
      self.generation = generation
    }

    // MARK: Public

    public let request: Homa.RerankRequest
    public let generation: Int
  }

  /// 模型回傳的原始排序；`apply` 才負責驗證與採納。
  public nonisolated struct RerankResult: Sendable {
    // MARK: Lifecycle

    public init(generation: Int, order: [Int], confidence: [Double]? = nil) {
      self.generation = generation
      self.order = order
      self.confidence = confidence
    }

    // MARK: Public

    public let generation: Int
    public let order: [Int]
    /// 逐候選的原始索引對位信心分數；模型未提供時為 `nil`。
    public let confidence: [Double]?
  }

  /// `prepare → take → run → apply → free`。
  ///
  /// `run` 只讀 job、只回 result；`apply` 自行驗 generation 與排列，失敗即整次丟棄。
  public nonisolated protocol RerankBackend: AnyObject, Sendable {
    func prepare() async throws
    func take(_ request: Homa.RerankRequest, generation: Int) async throws -> RerankJob
    func run(_ job: RerankJob) async throws -> RerankResult
    func apply(_ result: RerankResult, to job: RerankJob) async throws -> [Int]
    func cancel() async
    func free() async
  }

  public nonisolated enum RerankBackendError: Error, Equatable, Sendable {
    case notPrepared
    case disabled
    case tooManyCandidates(max: Int, actual: Int)
    case syllableCountOutOfRange(min: Int, max: Int, actual: Int)
    case processFailedToStart
    case processExited
    case timeout
    case invalidOutput
    case generationMismatch(expected: Int, actual: Int)
    case signatureInvalid
  }

  /// P398 的無模型轉接殼：只證明「接了 rerank 但沒有模型」時，順序與 P397 完全相同。
  ///
  /// P401 起同時滿足完整生命週期；真正的評分仍留給 Process／InProcess backend。
  public nonisolated final class NullRerankBackend: Homa.Reranker, RerankBackend, @unchecked Sendable {
    // MARK: Lifecycle

    public init() {}

    // MARK: Public

    /// 回 identity permutation；不做任何評分。
    public nonisolated func rank(_ request: Homa.RerankRequest) throws -> [Int] {
      Array(request.candidates.indices)
    }

    public nonisolated func prepare() async throws {}

    public nonisolated func take(
      _ request: Homa.RerankRequest,
      generation: Int
    ) async throws
      -> RerankJob {
      RerankJob(request: request, generation: generation)
    }

    public nonisolated func run(_ job: RerankJob) async throws -> RerankResult {
      RerankResult(generation: job.generation, order: Array(job.request.candidates.indices))
    }

    public nonisolated func apply(_ result: RerankResult, to job: RerankJob) async throws -> [Int] {
      guard result.generation == job.generation else {
        throw RerankBackendError.generationMismatch(
          expected: job.generation,
          actual: result.generation
        )
      }
      return try job.request.validatedOrder(result.order)
    }

    public nonisolated func cancel() async {}

    public nonisolated func free() async {}
  }
}
