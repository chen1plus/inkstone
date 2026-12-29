// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// MARK: - Tekkon.Composer

extension Tekkon {
  // MARK: - Syllable Composer

  /// 注音並擊處理的對外介面以注拼槽（Syllable Composer）的形式存在。
  /// 使用時需要單獨初期化為一個副本變數（因為是 Struct 所以必須得是變數）。
  /// 注拼槽只有四格：聲、介、韻、調。
  ///
  /// 因為是 String Literal，所以初期化時可以藉由 @input 參數指定初期已經傳入的按鍵訊號。
  /// 還可以在初期化時藉由 @arrange 參數來指定注音排列（預設為「.ofDachen」大千佈局）。
  @frozen
  public struct Composer: Codable, Hashable, Sendable {
    // MARK: Lifecycle

    // MARK: 注拼槽對外處理函式

    /// 初期化一個新的注拼槽。可以藉由 @input 參數指定初期已經傳入的按鍵訊號。
    /// 還可以在初期化時藉由 @arrange 參數來指定注音排列（預設為「.ofDachen」大千佈局）。
    /// - Parameters:
    ///   - input: 傳入的 String 內容，用以處理單個字元。
    ///   - arrange: 要使用的注音排列。
    ///   - correction: 是否對錯誤的注音讀音組合做出自動糾正處理。
    public init(
      _ input: String = "",
      arrange parser: MandarinParser = .ofDachen,
      correction: Bool = false
    ) {
      self.phonabetCombinationCorrectionEnabled = correction
      ensureParser(arrange: parser)
      receiveKey(fromString: input)
    }

    // MARK: Public

    /// 聲母。
    public internal(set) var consonant: Phonabet = .init()

    /// 介母。
    public internal(set) var semivowel: Phonabet = .init()

    /// 韻母。
    public internal(set) var vowel: Phonabet = .init()

    /// 聲調。
    public internal(set) var intonation: Phonabet = .init()

    /// 注音排列種類。預設情況下是大千排列（Windows / macOS 預設注音排列）。
    public internal(set) var parser: MandarinParser = .ofDachen

    /// 是否對錯誤的注音讀音組合做出自動糾正處理。
    public var phonabetCombinationCorrectionEnabled = false

    // 是否嚴格要求按照聲介韻調（consonant→semivowel→vowel→intonation）順序輸入。
    /// 啟用後，若 phonabet 要填入的 slot 比目前已填的最大 slot 更早（例如 vowel 已填而 semivowel 後到），
    /// 則該 phonabet 會被拒絕。聲調（intonation）永遠允許。
    /// 此特性僅供部分特殊場合使用，等同於停用並擊特性。
    public var enforceCSVTOrdering = false

    /// 內容值，會直接按照正確的順序拼裝自己的聲介韻調內容、再回傳。
    /// 注意：直接取這個參數的內容的話，陰平聲調會成為一個空白字元。
    /// 如果是要取不帶空白字元的注音的話，請使用「.getComposition()」而非「.value」。
    public var value: String {
      consonant.value + semivowel.value + vowel.value + intonation.value
    }

    /// 注拼槽內容是否為空。
    public var isEmpty: Bool {
      intonation.isEmpty && vowel.isEmpty && semivowel.isEmpty && consonant.isEmpty
    }

    /// 注拼槽內容是否可唸。
    public var isPronounceable: Bool {
      !vowel.isEmpty || !semivowel.isEmpty || !consonant.isEmpty
    }

    // MARK: - Misc Definitions

    /// 統計有效的聲介韻（調）個數。
    /// - Parameter withIntonation: 是否統計聲調。
    /// - Returns: 統計出的有效 Phonabet 個數。
    public func count(withIntonation: Bool = false) -> Int {
      [consonant.isValid, semivowel.isValid, vowel.isValid]
        .reduce((withIntonation && intonation.isValid) ? 1 : 0) { $0 + ($1 ? 1 : 0) }
    }

    /// 與 value 類似，這個函式就是用來決定輸入法組字區內顯示的注音內容，
    /// 但可以指定是否輸出教科書格式（注音的輕聲寫在左側）。
    /// - Parameter isTextBookStyle: 是否將輸出的注音結果轉成教科書排版格式。
    public func getComposition(isTextBookStyle: Bool = false) -> String {
      let valReturnZhuyin = value.swapping(" ", with: "")
      return isTextBookStyle ? cnvPhonaToTextbookStyle(target: valReturnZhuyin) : valReturnZhuyin
    }

    // 該函式僅用來獲取給 macOS InputMethod Kit 的內文組字區使用的顯示字串。
    public func getInlineCompositionForDisplay() -> String {
      getComposition()
    }

    /// 清除自身的內容，就是將聲介韻調全部清空。
    /// 嚴格而言，「注音排列」這個屬性沒有需要清空的概念，只能用 ensureParser 參數變更之。
    public mutating func clear() {
      consonant.clear()
      semivowel.clear()
      vowel.clear()
      intonation.clear()
    }

    // MARK: - Public Functions

    /// 用於偵測「某個輸入字元訊號的合規性」的函式。
    ///
    /// 注意：以標準大千排列判定按鍵合規性。
    /// - Parameters:
    ///   - key: 傳入的 UniChar 內容。
    public func inputValidityCheck(key inputKey: UInt16 = 0) -> Bool {
      guard let scalar = UnicodeScalar(inputKey) else { return false }
      return inputValidityCheck(charStr: String(scalar))
    }

    /// 用於偵測「某個輸入字元訊號的合規性」的函式。
    ///
    /// 注意：以標準大千排列判定按鍵合規性。
    /// - Parameters:
    ///   - charStr: 傳入的字元（String）。
    public func inputValidityCheck(charStr input: String) -> Bool {
      guard let scalar = input.unicodeScalars.first else { return false }
      return Tekkon.mapQwertyDachen[scalar] != nil
    }

    /// 接受傳入的按鍵訊號時的處理，處理對象為 String。
    /// 另有同名函式可處理 UniChar 與 Unicode Scalar 訊號。
    ///
    /// - Parameters:
    ///   - fromString: 傳入的 String 內容。
    @discardableResult
    public mutating func receiveKey(fromString inputStr: String = "") -> Bool {
      guard let input = inputStr.unicodeScalars.first else { return false }
      return receiveKey(fromScalar: input)
    }

    /// 接受傳入的按鍵訊號時的處理，處理對象為 Unicode Scalar。
    /// 另有同名函式可處理 UniChar 與 String 訊號。
    ///
    /// - Parameters:
    ///   - fromString: 傳入的 String 內容。
    @discardableResult
    public mutating func receiveKey(fromScalar input: Unicode.Scalar?) -> Bool {
      guard let input else { return false }
      return receiveKey(fromPhonabet: translate(key: input))
    }

    /// 接受傳入的按鍵訊號時的處理，處理對象為 UniChar。
    /// 其實也就是先將 UniChar 轉為 String 再交給某個同名異參的函式來處理而已。
    ///
    /// - Parameters:
    ///   - fromCharCode: 傳入的 UniChar 內容。
    @discardableResult
    public mutating func receiveKey(fromCharCode inputCharCode: UInt16 = 0) -> Bool {
      if let scalar = UnicodeScalar(inputCharCode) {
        return receiveKey(fromScalar: scalar)
      }
      return false
    }

    /// 接受傳入的按鍵訊號時的處理，處理對象為單個注音符號。
    /// 主要就是將注音符號拆分辨識且分配到正確的貯存位置而已。
    /// - Parameters:
    ///   - fromPhonabet: 傳入的單個注音符號字串。
    @discardableResult
    public mutating func receiveKey(fromPhonabet phonabet: Unicode.Scalar?) -> Bool {
      guard let phonabet else { return true }
      var thePhone: Phonabet = .init(phonabet)
      if phonabetCombinationCorrectionEnabled {
        switch phonabet {
        case "ㄧ", "ㄩ":
          if vowel.value == "ㄜ" { vowel <~ "ㄝ" }
        case "ㄜ":
          if "ㄨ".doesHave(semivowel.value) { semivowel <~ "ㄩ" }
          if "ㄧㄩ".doesHave(semivowel.value) { thePhone <~ "ㄝ" }
        case "ㄝ":
          if "ㄨ".doesHave(semivowel.value) { semivowel <~ "ㄩ" }
        case "ㄛ", "ㄥ":
          if phonabet == "ㄛ", semivowel.value == "ㄩ" { semivowel <~ "ㄨ" }
          if "ㄅㄆㄇㄈ".doesHave(consonant.value), semivowel.value == "ㄨ" { semivowel.clear() }
        case "ㄟ":
          if "ㄋㄌ".doesHave(consonant.value), semivowel.value == "ㄨ" { semivowel.clear() }
        case "ㄨ":
          if "ㄅㄆㄇㄈ".doesHave(consonant.value), "ㄛㄥ".doesHave(vowel.value) { vowel.clear() }
          if "ㄋㄌ".doesHave(consonant.value), "ㄟ".doesHave(vowel.value) { vowel.clear() }
          if "ㄜ".doesHave(vowel.value) { vowel <~ "ㄝ" }
          if "ㄝ".doesHave(vowel.value) { thePhone <~ "ㄩ" }
        case "ㄅ", "ㄆ", "ㄇ", "ㄈ":
          if ["ㄨㄛ", "ㄨㄥ"].contains(semivowel + vowel) { semivowel.clear() }
        default: break
        }
        if [.vowel, .intonation].contains(thePhone.type), "ㄓㄔㄕㄗㄘㄙ".doesHave(consonant.value) {
          switch (semivowel.value, consonant.value) {
          case ("ㄧ", _): semivowel.clear()
          case ("ㄩ", "ㄓ"), ("ㄩ", "ㄗ"): consonant <~ "ㄐ"
          case ("ㄩ", "ㄔ"), ("ㄩ", "ㄘ"): consonant <~ "ㄑ"
          case ("ㄩ", "ㄕ"), ("ㄩ", "ㄙ"): consonant <~ "ㄒ"
          default: break
          }
        }
      }
      // 個別情形需強制聲介韻調的輸入順序。大千排列為靜態一鍵一槽排列，低層槽序即可直接把守。
      if enforceCSVTOrdering {
        let newSlot = thePhone.type.rawValue // 1=consonant, 2=semivowel, 3=vowel, 4=intonation
        let maxFilledSlot = [
          intonation.isEmpty ? 0 : PhoneType.intonation.rawValue,
          vowel.isEmpty ? 0 : PhoneType.vowel.rawValue,
          semivowel.isEmpty ? 0 : PhoneType.semivowel.rawValue,
          consonant.isEmpty ? 0 : PhoneType.consonant.rawValue,
        ].max() ?? 0
        if newSlot != PhoneType.intonation.rawValue, newSlot < maxFilledSlot { return false }
      }

      switch thePhone.type {
      case .consonant: consonant = thePhone
      case .semivowel: semivowel = thePhone
      case .vowel: vowel = thePhone
      case .intonation: intonation = thePhone
      default: break
      }
      return true
    }

    /// 處理一連串的按鍵輸入。
    /// - Parameter givenSequence: 傳入的 String 內容，用以處理一整串擊鍵輸入。
    /// - Returns: 處理之後的結果。
    @discardableResult
    public mutating func receiveSequence(_ givenSequence: String = "") -> String {
      clear()
      // 使用 for 迴圈而非 forEach，以利 enforceCSVTOrdering 拒絕時提前終止。
      for char in givenSequence {
        if !receiveKey(fromString: char.description) { break }
      }
      return value
    }

    /// 專門用來響應使用者摁下 BackSpace 按鍵時的行為。
    /// 刪除順序：調、韻、介、聲。
    ///
    /// 基本上就是按順序從游標前方開始往後刪。
    public mutating func doBackSpace() {
      if !intonation.isEmpty {
        intonation.clear()
      } else if !vowel.isEmpty {
        vowel.clear()
      } else if !semivowel.isEmpty {
        semivowel.clear()
      } else if !consonant.isEmpty {
        consonant.clear()
      }
    }

    /// 用來偵測是否有調號的函式，預設情況下不判定聲調以外的內容的存無。
    /// - Parameters:
    ///   - withNothingElse: 追加判定「槽內是否僅有調號」。
    public func hasIntonation(withNothingElse: Bool = false) -> Bool {
      if !withNothingElse {
        return !intonation.isEmpty
      }
      return !intonation.isEmpty && vowel.isEmpty && semivowel.isEmpty && consonant.isEmpty
    }

    /// 檢證：傳入的按鍵序列是否為「按正確順序鍵入之合理讀音」。
    ///
    /// 以本注拼槽當前之注音排列解讀輸入，逐鍵重播進一份影子注拼槽，並觀察聲、介、韻、調
    /// 四槽的填值歷程。合格條件共五項：
    /// 一、每個字元皆為當前排列之合法按鍵、且於重播時被接受；
    /// 二、重播結束後組成之讀音可唸（`isPronounceable`）；
    /// 三、最終仍填著之各槽，其「最終值」首度出現之鍵序，須隨聲→介→韻→調之槽序單調不減；
    /// 四、重播期間若曾鍵入聲調，該聲調不得於最終狀態失落；
    /// 五、非 `suffixOnly` 時，不得以另一鍵改寫既有之槽值（即不接受「按錯再按對」之覆寫修正）。
    ///
    /// 條件三以「各槽最終值之首度出現鍵序」為準、不強求每一次寫入皆單調：同值之重複寫入
    /// 不留下可觀測之變化，亦不影響判定。條件五僅禁「以**另一鍵**改寫既有非空槽值」之修正
    /// 行為；同鍵之重寫與本就不可觀測之同值重寫皆不在禁止之列。
    ///
    /// 本函式僅為引擎層之結構檢定；讀音是否真實存在於辭典，屬 Lexicon 之權責、不在檢定範圍。
    /// - Parameters:
    ///   - input: 傳入的按鍵序列（如大千排列之「cl」）。
    ///   - suffixOnly: 傳入 true 時放寬條件五（容忍覆寫修正），供「只檢定尾段（後綴）」之呼叫端使用。
    /// - Returns: 是否符合上述條件。
    public func isSequentiallyTypedRawKeyOrder(
      _ input: some StringProtocol,
      suffixOnly: Bool = false
    )
      -> Bool {
      var shadow = self
      shadow.clear()
      // 槽序由本函式自行觀測，故不啟用引擎自帶之 CSVT 順序強制。
      shadow.enforceCSVTOrdering = false
      // 各槽之「值 → 該值首度出現之鍵序」。
      var firstSeenBySlot: [[String: Int]] = .init(repeating: [:], count: 4)
      var previousValues: [String] = .init(repeating: "", count: 4)
      // 各槽現值之寫入者（鍵面字元）；供條件五判定「是否以另一鍵改寫」。
      var lastWritingKeyBySlot: [String?] = .init(repeating: nil, count: 4)
      // 條件五僅於非 suffixOnly 模式下生效。
      let enforcesNoOverwriteCorrection = !suffixOnly
      var toneEverTyped = false
      var keyOrder = 0
      for scalar in input.unicodeScalars {
        let theKey = String(scalar)
        guard shadow.inputValidityCheck(charStr: theKey) else { return false }
        guard shadow.receiveKey(fromScalar: scalar) else { return false }
        let currentValues: [String] = [
          shadow.consonant.value, shadow.semivowel.value, shadow.vowel.value, shadow.intonation.value,
        ]
        for slotIndex in currentValues.indices {
          let value = currentValues[slotIndex]
          guard value != previousValues[slotIndex] else { continue }
          if enforcesNoOverwriteCorrection,
             !value.isEmpty,
             !previousValues[slotIndex].isEmpty,
             let previousWriter = lastWritingKeyBySlot[slotIndex],
             previousWriter != theKey { return false }
          lastWritingKeyBySlot[slotIndex] = value.isEmpty ? nil : theKey
          guard !value.isEmpty else { continue }
          if firstSeenBySlot[slotIndex][value] == nil {
            firstSeenBySlot[slotIndex][value] = keyOrder
          }
        }
        previousValues = currentValues
        toneEverTyped = toneEverTyped || !shadow.intonation.isEmpty
        keyOrder += 1
      }
      guard shadow.isPronounceable else { return false }
      guard !toneEverTyped || !shadow.intonation.isEmpty else { return false }
      var latestFirstSeen = -1
      let finalValues: [String] = [
        shadow.consonant.value, shadow.semivowel.value, shadow.vowel.value, shadow.intonation.value,
      ]
      for (slotIndex, value) in finalValues.enumerated() {
        guard !value.isEmpty else { continue }
        guard let firstSeen = firstSeenBySlot[slotIndex][value] else { return false }
        guard firstSeen >= latestFirstSeen else { return false }
        latestFirstSeen = firstSeen
      }
      return true
    }

    // 設定該 Composer 處於何種鍵盤排列分析模式。
    /// - Parameters:
    ///   - arrange: 給該注拼槽指定注音排列。
    public mutating func ensureParser(arrange: MandarinParser = .ofDachen) {
      parser = arrange
    }

    /// 拿取用來進行索引檢索用的注音字串。
    /// - Remark: 該字串結果不能為空，否則組字引擎會炸。
    /// - Parameter pronounceableOnly: 是否可以唸出。
    /// - Returns: 可用的查詢用注音字串，或者 nil。
    public func phonabetKeyForQuery(pronounceableOnly: Bool) -> String? {
      let readingKey = getComposition()
      let validKeyAvailable = pronounceableOnly ? isPronounceable : !readingKey.isEmpty
      return validKeyAvailable ? readingKey : nil
    }

    // MARK: Internal

    // MARK: - Parser Processing

    // 注拼槽對內處理用函式都在這一小節。

    /// 依標準大千排列翻譯傳入的按鍵訊號。
    /// - Parameters:
    ///   - key: 傳入的 String 訊號。
    internal mutating func translate(key: Unicode.Scalar) -> Unicode.Scalar? {
      Tekkon.mapQwertyDachen[key]
    }
  }
}

extension String {
  fileprivate func doesHave(_ target: String) -> Bool {
    has(string: target)
  }

  fileprivate func doesHave(_ target: Unicode.Scalar) -> Bool {
    has(scalar: target)
  }
}
