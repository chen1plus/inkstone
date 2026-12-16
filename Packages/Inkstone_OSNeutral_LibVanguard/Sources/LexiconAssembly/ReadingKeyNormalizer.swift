// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

// 該檔案使得 LXAssembly 擺脫對 Tekkon 的依賴。

extension String {
  /// 正規化合照表讀音鍵的空白分隔：預設移除空白，或代以指定的陰平記號。
  ///
  /// 工廠辭典的鍵本即注音符號（可含 `-` 分隔）；拼音鍵轉換已隨拼音輸入一併移除。
  mutating func convertToPhonabets(newFirstTone: String = "") {
    guard contains(" ") else { return }
    self = replacingOccurrences(of: " ", with: newFirstTone)
  }
}
