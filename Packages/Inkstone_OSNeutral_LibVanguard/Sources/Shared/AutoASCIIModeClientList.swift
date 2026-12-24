// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

// MARK: - AutoASCIIModeClientList

/// 「切換到指定 App 自動進入英文（英數）模式」之客體清單運算與判定。
///
/// 設計前提：只切換墨硯內建的英數模式（`isASCIIMode`），不變更系統輸入源（TIS），
/// 藉此避開 ABC 與中文輸入法之間反覆切換所造成的 IMK controller 重建與 MainActor 阻塞
/// （參見倉根 `Documents/InputMethodKitPhuquingRetarded.txt`）。
public enum AutoASCIIModeClientList {
  /// 去除頭尾空白與換行、剔除空字串、去除重複，並依字串升序排列。
  public static func normalize(_ rawIDs: [String]) -> [String] {
    let cleaned = rawIDs.compactMap { raw -> String? in
      let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
      return trimmed.isEmpty ? nil : trimmed
    }
    return Array(Set(cleaned)).sorted()
  }

  /// 加入一批識別碼（含使用者以多行文字貼入者；可含換行分隔）後回傳正規化清單。
  public static func adding(_ rawIDs: [String], to existing: [String]) -> [String] {
    let expanded = rawIDs.flatMap { $0.components(separatedBy: .newlines) }
    return normalize(existing + expanded)
  }

  /// 移除指定的識別碼集合。
  public static func removing(_ ids: Set<String>, from existing: [String]) -> [String] {
    guard !ids.isEmpty else { return normalize(existing) }
    return normalize(existing.filter { !ids.contains($0) })
  }

  /// 切換單一識別碼是否在清單內：已在則移除並回 `false`，不在則加入並回 `true`。
  @discardableResult
  public static func toggled(_ id: String, in existing: [String]) -> (list: [String], isNowIncluded: Bool) {
    let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return (normalize(existing), false) }
    if existing.contains(trimmed) {
      return (removing([trimmed], from: existing), false)
    }
    return (adding([trimmed], to: existing), true)
  }

  /// 輸入法選單「在此 App 自動使用英文模式」的勾選狀態（母開關開啟且 App 在清單內才打勾）。
  public static func menuItemIsChecked(
    enabled: Bool,
    clientList: [String],
    clientBundleIdentifier: String
  )
    -> Bool {
    enabled && clientList.contains(clientBundleIdentifier)
  }

  public struct MenuToggleResult: Equatable, Sendable {
    public let enabled: Bool
    public let clientList: [String]
    public let isNowActive: Bool

    public init(enabled: Bool, clientList: [String], isNowActive: Bool) {
      self.enabled = enabled
      self.clientList = clientList
      self.isNowActive = isNowActive
    }
  }

  /// 輸入法選單點擊的結果運算：
  /// - 目前已生效（母開關開且 App 在列）：移出清單（母開關維持原狀），回 `isNowActive: false`。
  /// - 目前未生效：開啟母開關並確保 App 在清單內（即使先前已在列、只是母開關關閉，也不會誤刪），
  ///   回 `isNowActive: true`。
  public static func toggledForMenu(
    enabled: Bool,
    clientList: [String],
    clientBundleIdentifier: String
  )
    -> MenuToggleResult {
    let trimmed = clientBundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
      return MenuToggleResult(enabled: enabled, clientList: normalize(clientList), isNowActive: false)
    }
    if enabled, clientList.contains(trimmed) {
      return MenuToggleResult(
        enabled: true, clientList: removing([trimmed], from: clientList), isNowActive: false
      )
    }
    return MenuToggleResult(
      enabled: true, clientList: adding([trimmed], to: clientList), isNowActive: true
    )
  }

  /// 判斷某次啟用是否應自動切換為英數模式。
  public static func shouldAutoSwitchToASCIIMode(
    clientBundleIdentifier: String,
    isServingIMEItself: Bool,
    enabled: Bool,
    clientList: [String]
  )
    -> Bool {
    guard enabled, !isServingIMEItself, !clientBundleIdentifier.isEmpty else { return false }
    return clientList.contains(clientBundleIdentifier)
  }
}
