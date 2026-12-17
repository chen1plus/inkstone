// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Homa
import Testing

@testable import LexiconAssembly

// MARK: - LXFacadeGramCacheInvalidationTests

/// 檢索快取（`unigramLRUCache`；其內容為 gram——含 POM 供應之 bigram／trigram——
/// 故不以 unigram 名之）的作廢契約測試。
///
/// 病灶（Phase 242）：`LXFacade.replaceData(textData:for:save:)` 與
/// `LXFacade.loadUserSymbolData(path:)` 會熱置換使用者子語言模組的資料，卻未作廢
/// `unigramsFor` 的 LRU 快取。同一行程內，只要某讀音在資料變更**之前**被查過一次，
/// 變更後的查詢就會持續拿到變更前的結果——直到其他狀態（`config`／原廠核心辭典世代／
/// POM 世代／額外掛載來源世代）恰巧變動而順帶作廢快取為止。
@Suite(.serialized)
struct LXFacadeGramCacheInvalidationTests {
  @Test
  func testReplaceDataInvalidatesGramCache() {
    defer { LXAssembly.LXFacade.disconnectFactoryDictionary() }
    let lx = LXAssembly.LXFacade(isCHS: false)
    let keyArray = ["ㄉㄜ˙", "ㄉㄜ˙", "ㄉㄜ˙"]
    let value = "乂乂乂"

    // ① 先查一次，令快取記住此讀音當下的結果（此時查無資料）。
    #expect(lx.lxQuerier.grams(for: keyArray).isEmpty)

    // ② 熱置換使用者詞語：加入該讀音下的詞條。
    lx.replaceData(
      textData: "\(value) \(keyArray.joined(separator: "-")) 0.0\n",
      for: .thePhrases,
      save: false
    )

    // ③ 同一讀音必須立即反映新資料，不得回傳置換前的空結果。
    #expect(lx.lxQuerier.grams(for: keyArray).map(\.current) == [value])
  }
}
