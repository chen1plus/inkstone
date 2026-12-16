// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

// MARK: - TypingMode

/// 打字模式枚舉：描述「factory 輸入方法」之下（即注音／磁帶系）的輸入風格。
///
/// 注意：`TypingMethod`（factory／codePoint／haninKeyboardSymbol／romanNumerals）
/// 是另一層「輸入方法」概念，兩者勿混淆。本枚舉僅在 `currentTypingMethod == .factory`
/// 時有意義。
public enum TypingMode: String, Equatable {
  /// 磁帶（Cin Cassette）模式：以使用者提供的鍵盤對照表輸入（部首筆畫等由磁帶承載；
  /// 雙拼已有原生實作，不復倚賴磁帶）。
  case cassette
  /// 注音鍵盤模式（Bopomofo Keyblock）。
  case bopomofoKeyblock
  /// 狂注模式（Furious Zhuyin Typing）：注音鍵盤＋快速自動切音節組句。
  ///
  /// 本值之可達性由 `prefs.furiousTypingEnabled4Zhuyin` 決定，出廠預設為 `false`。
  ///   **中英混合輸入回退不再是本值之否決者**（P273）：兩者可以並存，惟彼時 ASCII 按鍵
  ///   仍走 `MixedAlphanumericalTypewriter`（見 `handleComposition` 之分派）——本值於該
  ///   情境之語意為「狂注之讀音素材＝混打緩衝」，而非「ASCII 按鍵逕由狂打吸收」。
  case zhuyinFuriousTyping

  // MARK: Public

  /// 該打字模式用於「內文模式提示」（於對接輸入客體時顯示）的 i18n key。
  public var i18nKey4InlineModeHint: String {
    "i18n:TypingMode.i18nKey4InlineModeHint.\(rawValue)"
  }
}

extension InputHandlerProtocol {
  /// 當前打字模式（於 `currentTypingMethod == .factory` 時才有意義）。
  ///
  /// 判定順序：磁帶優先於一切；狂打要求狂打開關＋非逐字選字；
  /// 其餘為注音鍵盤模式。
  ///
  /// - Important: **注音側與「中英混合輸入回退」可以並存**（P273 起；P258–P272 期間
  ///   前者被後者否決）。兩者對**同一批 ASCII 按鍵**各執一義：回退把該批按鍵先當注音、
  ///   整段不再構成讀音時才回退為原始 ASCII；狂打則要求連續注音即時自動切音節。
  ///   **分工**：按鍵仍由回退之打字機接管（它本即「同一批按鍵之消化器」），而其 ASCII
  ///   緩衝區即狂打之「未完成讀音」素材 ⇒ copilot 候選窗據以顯示（見 `furiousFrontContext`
  ///   之資料源分流）。**純狂打之自動切音節在此情境下不生效**——自動切音節會把逐鍵累積中
  ///   的緩衝區提早固化，與回退「先吸收、整段不成立才回退」之語義相衝（見
  ///   `isZhuyinFuriousTypingModeEffective`）。
  public var typingMode: TypingMode {
    if prefs.cassetteEnabled { return .cassette }
    if prefs.furiousTypingEnabled4Zhuyin, !prefs.useSCPCTypingMode {
      return .zhuyinFuriousTyping
    }
    return .bopomofoKeyblock
  }

  /// 「中英混合輸入回退」與「注音狂打」並存之合取閘——即「混打緩衝區正充當狂打之讀音素材」。
  ///
  /// - Important: 本旗子**不是** `isFuriousTypingModeEffective` 之同義詞，而是它的一個
  ///   **限定子集**：狂打之模式判定（`typingMode`）與按鍵之接管者（`handleComposition` 之
  ///   分派）自 P273 起脫鉤 ⇒ 本旗子即「狂打之讀音素材確實存在於混打緩衝區」之唯一判準。
  ///   凡「以讀音素材為前提」之狂打特性（copilot 候選窗、前方預覽、未完成讀音之顯示源）
  ///   一律問本旗子；凡「以連續注音之自動切音節為前提」者（簡拼 cells、自動切音節、固化）
  ///   仍問 `isZhuyinFuriousTypingModeEffective`——彼等會把逐鍵累積中之緩衝區提早固化，
  ///   與回退「先吸收、整段不成立才回退」之語義相衝。
  public var mixedAlnumZhuyinFuriousInEffect: Bool {
    currentTypingMethod == .factory
      && prefs.mixedAlphanumericalEnabled
      && typingMode == .zhuyinFuriousTyping
  }
}
