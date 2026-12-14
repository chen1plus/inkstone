// (c) 2025 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Homa

extension LXAssembly {
  /// P405 的接線骨架：把「按鍵後排程」與「真正 rerank」之間的非同步邊界固定下來。
  ///
  /// 這一層刻意不接生產路徑：沒有 `InputSession`、沒有偏好觀察、沒有 UI。
  /// 它只保證三件事——debounce、generation 守門、fail-open；真正的 backend 仍由
  /// `RerankSession` 注入。若日後接線，commit 端只讀 `assembler.assembledSentence`。
  @MainActor
  public final class RerankCoordinator {
    // MARK: Lifecycle

    public init(
      session: RerankSession,
      debounceNanoseconds: UInt64 = 40_000_000
    ) {
      self.session = session
      self.debounceNanoseconds = debounceNanoseconds
    }

    // MARK: Public

    /// 最後一次「排程後仍有效」的結果；被取消或 generation 已過期的不寫入。
    public private(set) var lastOutcome: RerankOutcome?
    /// 排程次數，含被下一次排程取消者。
    public private(set) var scheduledCount = 0
    /// 真正跑完 session 並寫回 `lastOutcome` 的次數。
    public private(set) var completedCount = 0
    /// 因為 generation 已過期而丟棄的次數（排程前或 session 回來後）。
    public private(set) var staleDropCount = 0

    /// 排程一次；同一時間只有最後一次排程會存活。
    public func schedule(
      _ assembler: Homa.Assembler,
      context: String,
      tau: Double = 0
    ) {
      scheduledCount += 1
      let generation = assembler.rerankGeneration
      task?.cancel()
      task = Task { @MainActor [weak self] in
        guard let self else { return }
        try? await Task.sleep(nanoseconds: self.debounceNanoseconds)
        guard !Task.isCancelled else { return }
        guard assembler.rerankGeneration == generation else {
          self.staleDropCount += 1
          return
        }
        let outcome = await self.session.rerank(assembler, context: context, tau: tau)
        guard assembler.rerankGeneration == generation else {
          self.staleDropCount += 1
          return
        }
        self.lastOutcome = outcome
        self.completedCount += 1
      }
    }

    public func cancel() {
      task?.cancel()
      task = nil
    }

    // MARK: Private

    private let session: RerankSession
    private let debounceNanoseconds: UInt64
    private var task: Task<(), Never>?
  }
}
