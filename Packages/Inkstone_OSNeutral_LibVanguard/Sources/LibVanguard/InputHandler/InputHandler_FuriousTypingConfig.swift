// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.
import Foundation

// MARK: - FuriousTypingConfig

/// 狂注模式（Furious Zhuyin Typing Mode）專用的執行期狀態容器。
public struct FuriousTypingConfig: Sendable, Equatable {
  // MARK: Lifecycle

  public init(highlightOverride: CandidateInState? = nil) {
    self.highlightOverride = highlightOverride
  }

  // MARK: Public

  /// 狂打 copilot 窗之高亮候選（**當拍消費**：讀畢即歸零）。
  public var highlightOverride: CandidateInState?

  public static func == (lhs: Self, rhs: Self) -> Bool {
    lhs.highlightOverride?.keyArray == rhs.highlightOverride?.keyArray
      && lhs.highlightOverride?.value == rhs.highlightOverride?.value
  }

  /// 重設整批執行期狀態（狀態重置之複位粒度）。
  public mutating func resetAll() {
    highlightOverride = nil
  }
}
