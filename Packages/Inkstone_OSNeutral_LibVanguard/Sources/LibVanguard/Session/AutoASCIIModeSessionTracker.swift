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

  /// 記錄共用英數旗標被自動改寫前的原值，並記下觸發改寫的客體識別碼。
  ///
  /// 共用旗標只有一份，故須記住是誰使它變成 `true`，才能在後續 activation 判斷
  /// 「自動英文是否仍對該客體生效」（見 ``consumeOriginalSharedIfRestorable(enabled:clientList:)``）。
  func recordOriginalSharedIfNeeded(_ value: Bool, owner bundleID: String) {
    lock.lock()
    defer { lock.unlock() }
    if originalShared == nil {
      originalShared = value
      originalSharedOwner = bundleID
    }
  }

  /// 依當下的偏好狀態決定是否取用共用原值。
  ///
  /// - 母開關關閉，或觸發改寫的客體已不在清單內：消費並回傳原值（供還原）。
  /// - 母開關仍開且該客體仍在清單內：不消費、回傳 `nil`。此時其他（清單外）客體的啟用
  ///   原本就該沿用共用的英數狀態，不得把共用旗標還原掉。
  func consumeOriginalSharedIfRestorable(enabled: Bool, clientList: [String]) -> Bool? {
    lock.lock()
    defer { lock.unlock() }
    guard let value = originalShared else { return nil }
    if enabled, let owner = originalSharedOwner, clientList.contains(owner) {
      return nil
    }
    originalShared = nil
    originalSharedOwner = nil
    return value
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
    originalSharedOwner = nil
  }

  // MARK: Private

  private let lock = NSLock()
  private var originalPerClient: [String: Bool] = [:]
  private var originalShared: Bool?
  private var originalSharedOwner: String?
}
