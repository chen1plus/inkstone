// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

#if canImport(AppKit)
  import AppKit
#endif

/// 中英混打時，判斷「整段 ASCII 緩衝是否為意圖明確的英文單字」。
///
/// 僅在混打緩衝為一般英文詞形（見呼叫端）且既有槽序檢定已排除其為注音時才詢問本型別；
/// 詢問結果為真者，按空白鍵即整段確認原文＋半形空白，不進 auto-split。
enum MixedAlnumEnglishWordChecker {
  /// 快取已問過之詞形，避免同段反覆詢問系統拼字檢查。
  private static var cache: [String: Bool] = [:]
  private static let lock = NSLock()

  static func isEnglishWord(_ text: String) -> Bool {
    guard !text.isEmpty else { return false }
    lock.lock()
    if let cached = cache[text] {
      lock.unlock()
      return cached
    }
    lock.unlock()

    let answer = lookup(text)

    lock.lock()
    if cache.count >= 4096 { cache.removeAll(keepingCapacity: true) }
    cache[text] = answer
    lock.unlock()
    return answer
  }

  private static func lookup(_ text: String) -> Bool {
    #if canImport(AppKit)
      // 系統英文拼字檢查：使用者在一般英文辭書語境下可辨識之單字（含首字母大寫）。
      // 須明示英文語系：不指定時系統會以使用者偏好的語系自動判定，非英文語系之辭書
      // 會把 `ellos`／`ellod` 這類字母串誤判為合法單字，令混輸緩衝被整段當成英文。
      // `checkSpelling` 回傳第一個拼錯字範圍；完全無錯時其 length 為 0。
      var languages: [String] = []
      let preferred = NSSpellChecker.shared.language()
      if preferred.hasPrefix("en") { languages.append(preferred) }
      for fallback in ["en", "en_GB"] where !languages.contains(fallback) {
        languages.append(fallback)
      }
      for language in languages {
        let misspelledRange = NSSpellChecker.shared.checkSpelling(
          of: text,
          startingAt: 0,
          language: language,
          wrap: false,
          inSpellDocumentWithTag: 0,
          wordCount: nil
        )
        if misspelledRange.length == 0 { return true }
      }
      return false
    #else
      return false
    #endif
  }
}
