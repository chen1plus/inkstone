// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

// MARK: - AutoASCIIModeSessionTracker

/// 記錄「被指定 App 自動英文功能改寫成 `true` 之前的英數模式原值」，供母開關關閉或 App 移出清單後還原。
///
/// 之所以不直接寫進 `isASCIIModeForEachClient` 而不做記錄，是因為該字典同時也記錄使用者手動按
/// Shift 的結果；若不記下原值，使用者一關母開關或移除 App，先前被功能開啟的 `true` 會繼續殘留。
/// 以 `NSLock` 保護字典，以符合 Swift 6 嚴格並行檢查（跨平台可用，無平台 API 依賴）。
internal final class AutoASCIIModeSessionTracker: @unchecked Sendable {
  // MARK: Public

  static let shared = AutoASCIIModeSessionTracker()

  func recordOriginalPerClientIfNeeded(_ value: Bool, for bundleID: String) {
    lock.lock()
    defer { lock.unlock() }
    if originalPerClient[bundleID] == nil {
      originalPerClient[bundleID] = value
    }
  }

  /// 取出並移除該客體的原值（消費一次後即清除，避免之後誤還原手動切換的狀態）。
  func consumeOriginalPerClient(for bundleID: String) -> Bool? {
    lock.lock()
    defer { lock.unlock() }
    return originalPerClient.removeValue(forKey: bundleID)
  }

  func recordOriginalSharedIfNeeded(_ value: Bool) {
    lock.lock()
    defer { lock.unlock() }
    if originalShared == nil {
      originalShared = value
    }
  }

  func consumeOriginalShared() -> Bool? {
    lock.lock()
    defer { lock.unlock() }
    defer { originalShared = nil }
    return originalShared
  }

  /// 使用者手動切換英數模式時，使對應追蹤紀錄失效，避免之後的還原覆寫使用者的明確選擇。
  func discardOriginalPerClient(for bundleID: String) {
    lock.lock()
    defer { lock.unlock() }
    originalPerClient[bundleID] = nil
  }

  func discardOriginalShared() {
    lock.lock()
    defer { lock.unlock() }
    originalShared = nil
  }

  // MARK: Private

  private let lock = NSLock()
  private var originalPerClient: [String: Bool] = [:]
  private var originalShared: Bool?
}
