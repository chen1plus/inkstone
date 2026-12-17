// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

public enum ChineseConverter {
  // MARK: Public

  /// 將操作對象內的橫排標點轉為縱排標點。
  /// 本來是不推薦使用的，但某些極端的排版情形下、使用的中文字型不支援縱排標點自動切換，才需要這個功能。
  /// - Parameters:
  ///   - target: 轉換目標。
  ///   - convert: 是否真的執行此操作。不填寫的話，該函式不執行。
  public static func hardenVerticalPunctuations(target: inout String, convert: Bool = false) {
    guard convert else { return }
    for neta in Self.punctuationConversionTable {
      target = target.replacingOccurrences(of: neta.0, with: neta.1)
    }
  }

  /// 將指定字串內的小寫漢字數字轉換為大寫，會對轉換對象進行直接修改操作。
  /// - Parameter target: 轉換對象。
  public static func ensureCurrencyNumerals(target: inout String) {
    let prefs = PrefMgr.sharedSansDidSetOps
    if !prefs.currencyNumeralsEnabled { return }
    for key in currencyNumeralDictTable.keys {
      guard let result = currencyNumeralDictTable[key] else { continue }
      if IMEApp.currentInputMode == .imeModeCHS {
        target = target.replacingOccurrences(of: key, with: result.2) // Simplified Chinese
        continue
      }
      switch prefs.kanjiConversionPreferences {
      case 1: target = target.replacingOccurrences(of: key, with: result.0) // KangXi
      default: target = target.replacingOccurrences(of: key, with: result.1) // Contemporary
      }
    }
  }

  // MARK: Private

  private static let punctuationConversionTable: [(String, String)] = [
    ("【", "︻"), ("】", "︼"), ("〖", "︗"), ("〗", "︘"), ("〔", "︹"), ("〕", "︺"), ("《", "︽"), ("》", "︾"),
    ("〈", "︿"), ("〉", "﹀"), ("「", "﹁"), ("」", "﹂"), ("『", "﹃"), ("』", "﹄"), ("｛", "︷"), ("｝", "︸"),
    ("（", "︵"), ("）", "︶"), ("［", "﹇"), ("］", "﹈"), ("…", "⋮"),
  ]

  /// 漢字數字大寫轉換專用辭典，順序為：康熙、當代繁體中文、簡體中文。
  private static let currencyNumeralDictTable: [String: (String, String, String)] = [
    "一": ("壹", "壹", "壹"), "二": ("貳", "貳", "贰"), "三": ("叄", "參", "叁"),
    "四": ("肆", "肆", "肆"), "五": ("伍", "伍", "伍"), "六": ("陸", "陸", "陆"),
    "七": ("柒", "柒", "柒"), "八": ("捌", "捌", "捌"), "九": ("玖", "玖", "玖"),
    "十": ("拾", "拾", "拾"), "百": ("佰", "佰", "佰"), "千": ("仟", "仟", "仟"),
    "万": ("萬", "萬", "万"), "〇": ("零", "零", "零"),
  ]
}
