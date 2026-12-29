// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// 注音自動切音節判準之回歸測試。
//
// 直接驅動生產實作（`Tekkon.Composer.shouldAutoChopPhonabets(byTyping:)`），
// 不自帶測試端之參考實作——以免出現兩份各自演化之判準。
//
// 三項地面真相（僅標準大千排列；其餘鍵盤排列已自引擎移除）：
//   ① 合法單音節編碼之**每一個中途前綴**皆不得觸發切音節；
//   ② 音節交界處**必須**切（殘餘漏切率 < 5%）；
//   ③ 單聲母縮寫（`ess`＝ㄍㄋㄋ）須得三顆鍵。
//
// 語料（1485 列讀音）**不另抄一份**，而是自 `Tests/TekkonTests/TestAssets_Tekkon/`
// 之素材檔按 `#filePath` 就地解析——故語料仍為單一正本。素材檔之六個鍵序欄皆屬已移除之
// 動態排列，故此處只用其讀音欄（$READING），鍵序一概由大千鍵表即場推導。

import Foundation
import Tekkon
import Testing

// MARK: - AutoChopCorpus

enum AutoChopCorpus {
  // MARK: Internal

  struct Row: Sendable {
    var reading: String
  }

  /// 唯一支援之注音排列。
  static let layouts: [(name: String, parser: Tekkon.MandarinParser)] = [
    ("Dachen", .ofDachen),
  ]

  /// 素材檔內之資料列總數（**未**過濾）。與 `rows.count` 併用即得「解析損失率」。
  ///
  /// 兩者都報出來，「沒讀到」與「讀到了但濾掉幾列」才分得開：**語料讀不到時必須大聲失敗**。
  static var rawRowCount: Int { parsed.raw }

  /// 載入診斷（附於一切依賴語料之斷言）。
  static var diagnostic: String { parsed.report }

  /// 自素材檔解析 `testTable4DynamicLayouts` 之讀音欄。僅解析一次，`rows` 與 `rawRowCount` 共用。
  static var rows: [Row] { parsed.rows }

  /// 由大千鍵表反推「注音符號 → 按鍵」。
  ///
  /// **不**取用 Tekkon 之 internal 鍵表——改以純公開 API 逐鍵探測：把每個候選鍵餵進一枚空
  /// `Composer`，看它填入哪個槽。大千是一鍵一注音，故此探測即其鍵表之逆。
  /// 同一符號多鍵時取候選序中最早者。
  static func staticKeys(for parser: Tekkon.MandarinParser) -> [Unicode.Scalar: Unicode.Scalar] {
    var result: [Unicode.Scalar: Unicode.Scalar] = [:]
    for ch in candidateKeys {
      guard let scalar = ch.unicodeScalars.first else { continue }
      var composer = Tekkon.Composer(arrange: parser)
      composer.receiveKey(fromScalar: scalar)
      let slots = [composer.consonant, composer.semivowel, composer.vowel, composer.intonation]
      let filled = slots.filter { !$0.isEmpty }
      guard filled.count == 1, let phonabet = filled.first else { continue }
      if result[phonabet.scalarValue] == nil { result[phonabet.scalarValue] = scalar }
    }
    return result
  }

  /// 讀音字元之地面真值（語料之讀音域）。
  ///
  /// 素材檔之讀音欄只含注音符號（U+3105…U+3129）與四種已標聲調（陰平以空字串表示）。
  /// 以 ASCII 判定，反引號（`` `NULL``、「無此鍵」之標記）與空白字元皆不屬之，不得填入任何槽。
  static func isReadingCharacter(_ ch: Character) -> Bool {
    ch.unicodeScalars.allSatisfy { (0x3105 ... 0x3129).contains($0.value) || "ˊˇˋ˙".unicodeScalars.contains($0) }
  }

  // MARK: Private

  private static let parsed: (rows: [Row], raw: Int, report: String) = {
    var loadedRows: [Row] = []
    var raw = 0
    // 素材檔之候選路徑。**第一個是正解**（`#filePath` 之目錄 ＋ 相對路徑），其餘為非 Darwin
    // 環境之保險：本檔先前曾**靜默**失敗（只以魔數下界間接失手）⇒ 寧可多試幾條並把結果全數回報。
    let anchorDir = (#filePath as NSString).deletingLastPathComponent as String
    let candidates: [String] = [
      URL(fileURLWithPath: anchorDir).appendingPathComponent("TestAssets_Tekkon/Tekkon_TestData.swift").path,
      (anchorDir as NSString).appendingPathComponent("TestAssets_Tekkon/Tekkon_TestData.swift"),
      (anchorDir as NSString).appendingPathComponent("TestAssets_Tekkon: Tekkon_TestData.swift"),
    ]
    var attempts: [String] = []
    var text: String?
    for candidate in candidates {
      let exists = FileManager.default.fileExists(atPath: candidate)
      guard let data = try? Data(contentsOf: URL(fileURLWithPath: candidate)) else {
        attempts.append("FAIL(absent, exists=\(exists)) \(candidate)")
        continue
      }
      // 讀到了但解不成 UTF-8 時**不中斷**——可能只是挑錯了檔（例如同名的目錄），續試其餘候選。
      guard let decoded = String(data: data, encoding: String.Encoding.utf8) else {
        attempts.append("FAIL(not-utf8, bytes=\(data.count)) \(candidate)")
        continue
      }
      attempts.append("OK(bytes=\(data.count)) \(candidate)")
      text = decoded
      break
    }
    func giveUp(_ why: String) -> (rows: [Row], raw: Int, report: String) {
      ([Row](), 0, "#filePath=\(#filePath)\n" + why + "\n" + attempts.joined(separator: "\n"))
    }
    guard let text else { return giveUp("素材檔全數候選路徑讀取失敗。") }
    // 行尾正規化：素材檔在版控內為 LF，但 checkout 可能改寫為 CRLF。
    let lines = text.replacingOccurrences(of: "\r\n", with: "\n")
      .replacingOccurrences(of: "\r", with: "\n")
      .components(separatedBy: "\n")
    guard let start = lines.firstIndex(where: { $0.contains("let testTable4DynamicLayouts = \"\"\"") }),
          let end = lines[start...].firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "\"\"\"" })
    else { return giveUp("已讀到 \(text.count) 字元，但找不到表格之起訖錨點（前 120 字：\(text.prefix(120))）。") }
    // `start + 1` 為表頭列（`$READING Dachen26 …`），故自 `start + 2` 起。
    for line in lines[(start + 2) ..< end] {
      raw += 1
      let parts: [String] = line.split(separator: " ").map { String($0).replacingOccurrences(of: "_", with: " ") }
      guard parts.count == 6 else { continue }
      let reading: String = parts[0]
      // 校驗閘：讀音欄若含注音符號／聲調以外之字元即整列剔除（例如「無此鍵」之反引號標記）。
      // 不設此閘時，該等字元會被當成讀音餵給鍵表反推——而鍵表對「非注音字元」之反應無定義，
      // 遂生成出不可鍵入之鍵序。
      guard reading.allSatisfy(Self.isReadingCharacter) else { continue }
      loadedRows.append(Row(reading: reading))
    }
    return (loadedRows, raw, "已解析：raw=\(raw)、kept=\(loadedRows.count)。")
  }()

  /// 鍵面字元之地面真值：大千排列之按鍵域僅 ASCII 數字與小寫字母。
  ///
  /// 反引號與空白字元不在其列——素材檔內反引號只作「無此鍵」之標記（`` `NULL``），
  /// 而 `staticKeys(for:)` 先前把兩者一併當成候選鍵，遂把反引號登記成某注音符號之按鍵。
  /// **此為測試之輸入域缺陷，非判準之缺陷。**
  static func isKeyCharacter(_ ch: Character) -> Bool {
    ch.isASCII && (ch.isLetter || ch.isNumber)
  }

  /// 單一按鍵之候選集（大千排列之鍵面字元）。
  private static let candidateKeys: [Character] =
    Array("0123456789").filter(isKeyCharacter) + Array("abcdefghijklmnopqrstuvwxyz")
}

// MARK: - PhonabetAutoChopPredicateTests

@Suite("自動切音節判準", .serialized)
struct PhonabetAutoChopPredicateTests {
  // MARK: Internal

  /// ① 合法單音節編碼之每一個中途前綴皆不得觸發切音節。
  ///
  /// 覆蓋標準大千排列：語料之 1485 列讀音以鍵表反推全部前綴。
  @Test("判準不得在單一音節內誤切")
  func phonabetAutoChopNeverFiresWithinASyllable() {
    #expect(
      !AutoChopCorpus.rows.isEmpty,
      "語料解析失敗——素材檔路徑或格式已變：\n\(AutoChopCorpus.diagnostic)"
    )
    var offenders: [String] = []
    var steps = 0

    // 前綴集由 `allReadings` 就地推導——索引只答「是否為前綴」，不暴露 `allPrefixes`，
    // 故此處自行展開、再逐條以 `isPrefix` 交叉驗證。
    let allReadings = Tekkon.SyllableIndex.shared(parser: .ofDachen).readings
    var allPrefixes: Set<String> = []
    for reading in allReadings {
      for length in 1 ... reading.count { allPrefixes.insert(String(reading.prefix(length))) }
    }
    for layout in AutoChopCorpus.layouts {
      let keyMap = AutoChopCorpus.staticKeys(for: layout.parser)
      // 輸入域不變式：反推所得之按鍵一律須為鍵面字元。**此行即本檔之迴歸釘**——
      // 先前之候選鍵含反引號與空白字元，反推遂把它們登記成某注音符號之按鍵，而由合法讀音之前綴
      // 生成出**不可鍵入**之鍵序。
      #expect(
        keyMap.values.allSatisfy { AutoChopCorpus.isKeyCharacter(Character(String($0))) },
        "\(layout.name) 之反推鍵表含非鍵面字元：\(keyMap.values.map { String($0) }.sorted())"
      )
      for reading in allPrefixes.sorted() {
        let keys: [Character] = reading.compactMap { ch in
          ch.unicodeScalars.first.flatMap { keyMap[$0] }.map { Character(String($0)) }
        }
        guard keys.count == reading.count else { continue }
        var composer = Tekkon.Composer(arrange: layout.parser)
        for (step, key) in keys.enumerated() {
          steps += 1
          if composer.shouldAutoChopPhonabets(byTyping: key) {
            let shown = key.isASCII && !key
              .isWhitespace ? "\(key)" : "U+\(String(key.unicodeScalars.first!.value, radix: 16, uppercase: true))"
            offenders.append("\(layout.name)/\(reading)/拍\(step)/鍵`\(shown)`")
          }
          composer.receiveKey(fromScalar: key.unicodeScalars.first)
        }
      }
      // 語料之讀音欄亦逐列覆驗：每列讀音須能完整反推為鍵序且全數為已知前綴。
      for row in AutoChopCorpus.rows {
        let keys: [Character] = row.reading.compactMap { ch in
          ch.unicodeScalars.first.flatMap { keyMap[$0] }.map { Character(String($0)) }
        }
        guard keys.count == row.reading.count else { continue }
        var composer = Tekkon.Composer(arrange: layout.parser)
        for (step, key) in keys.enumerated() {
          steps += 1
          if composer.shouldAutoChopPhonabets(byTyping: key) {
            offenders.append("\(layout.name)/\(row.reading)/拍\(step)/鍵`\(key)`")
          }
          composer.receiveKey(fromScalar: key.unicodeScalars.first)
        }
      }
    }

    // 下界改以**結構**表達，不再釘死魔數：語料須幾近全數解析成功、且受檢步數須成規模。
    #expect(
      AutoChopCorpus.rawRowCount > 1_000,
      "素材檔之資料列僅 \(AutoChopCorpus.rawRowCount)：\n\(AutoChopCorpus.diagnostic)"
    )
    // 門檻取 95% 以為餘裕，意在攔住「整批讀不到」與「大規模解析失敗」，而非逐列計較。
    #expect(
      AutoChopCorpus.rows.count >= AutoChopCorpus.rawRowCount * 95 / 100,
      "語料解析損失過大：\(AutoChopCorpus.rows.count) / \(AutoChopCorpus.rawRowCount)"
    )
    // 步數下界僅表達「已覆蓋全部前綴與語料讀音」之規模；單一排列下界相應收斂。
    #expect(steps > 2_000, "受檢步數僅 \(steps)：\n\(AutoChopCorpus.diagnostic)")
    #expect(offenders.isEmpty, "誤切 \(offenders.count) 次：\(offenders.prefix(10))")
  }

  /// ② 音節交界處必須切。地面真相：A ＝ 一完整合法讀音；本鍵若**不能**把 A 延伸成更長之
  /// 合法前綴，則 A 須先固化 ⇒ 必切（聲調鍵除外：聲調寫入聲調槽向來由既有管線固化）。
  ///
  /// 以標準大千鍵序（由讀音欄即場推導）重建每一列之組字器狀態，再逐鍵探測。
  @Test("判準須在音節交界處切分")
  func phonabetAutoChopFiresAtJunctions() {
    #expect(
      !AutoChopCorpus.rows.isEmpty,
      "語料解析失敗——素材檔路徑或格式已變：\n\(AutoChopCorpus.diagnostic)"
    )
    let index = Tekkon.SyllableIndex.shared(parser: .ofDachen)
    let layout = AutoChopCorpus.layouts[0]
    let keyMap = AutoChopCorpus.staticKeys(for: layout.parser)
    var checked = 0
    var missed = 0
    var sample: [String] = []

    for row in AutoChopCorpus.rows {
      let rowKeys: [Character] = row.reading.compactMap { ch in
        ch.unicodeScalars.first.flatMap { keyMap[$0] }.map { Character(String($0)) }
      }
      // 僅納入可完整反推且全為鍵面字元之讀音。
      guard rowKeys.count == row.reading.count,
            rowKeys.allSatisfy({ AutoChopCorpus.isKeyCharacter($0) })
      else { continue }
      var composer = Tekkon.Composer(arrange: layout.parser)
      for key in rowKeys { composer.receiveKey(fromScalar: key.unicodeScalars.first) }
      let preContent = composer.getComposition()
      // 以該列自身之鍵（去重）作為交界探測鍵：任一鍵未能使合法前綴變長即屬交界。
      for key in Set(rowKeys).sorted() {
        // 聲調鍵（幫、ˊ、ˇ、ˋ、˙）：寫入聲調槽由既有管線固化，不屬本案。
        // 此間接以引擎之鍵表判定（該鍵單獨餵入聲調槽者即聲調鍵）。
        if let scalar = key.unicodeScalars.first {
          var probeTone = Tekkon.Composer(arrange: layout.parser)
          probeTone.receiveKey(fromScalar: scalar)
          if !probeTone.intonation.isEmpty { continue }
        }
        var probe = composer
        probe.receiveKey(fromScalar: key.unicodeScalars.first)
        let postContent = probe.getComposition()
        let greedy = index.isPrefix(postContent) && postContent.count > preContent.count
        guard !greedy else { continue }
        checked += 1
        if !composer.shouldAutoChopPhonabets(byTyping: key) {
          missed += 1
          if sample.count < 5 { sample.append("\(layout.name)/\(preContent)+`\(key)`") }
        }
      }
    }

    // 同上：交界數之下界為結構量（0 即語料未載入）；「不得漏切」由 `missed` 承擔。
    #expect(checked > 0, "受檢交界僅 \(checked)：\n\(AutoChopCorpus.diagnostic)")
    // 以 5% 為漏切率上限（殘餘之成因由局部判準無從分離，屬已知界線）。
    let rate = Double(missed) * 100 / Double(max(checked, 1))
    #expect(rate < 5, "漏切率 \(rate)%（\(missed)/\(checked)）；樣本：\(sample)")
  }

  /// ③ 單聲母縮寫：`ess`（大千：ㄍ＝`e`、ㄋ＝`s`）須得三顆鍵。
  @Test("單聲母縮寫須成三個單符號音節")
  func singlePhonabetAbbreviationIsCommittedAsThreeKeys() {
    #expect(type("ess", parser: .ofDachen) == ["ㄍ", "ㄋ", "ㄋ"])
    #expect(type("ss", parser: .ofDachen) == ["ㄋ", "ㄋ"])
    // 反向護欄：完整讀音不得被切碎。
    #expect(type("1u0", parser: .ofDachen) == ["ㄅㄧㄢ"])
  }

  // MARK: Private

  /// 以生產判準實際驅動一次輸入，回傳送入組字器之音節序列。
  private func type(_ keys: String, parser: Tekkon.MandarinParser) -> [String] {
    var composer = Tekkon.Composer(arrange: parser)
    var committed: [String] = []
    for key in keys {
      let chopped = composer.shouldAutoChopPhonabets(byTyping: key)
      if chopped, let reading = composer.phonabetKeyForQuery(pronounceableOnly: true) {
        committed.append(reading)
        composer.clear()
      }
      composer.receiveKey(fromScalar: key.unicodeScalars.first)
    }
    if let last = composer.phonabetKeyForQuery(pronounceableOnly: true) { committed.append(last) }
    return committed
  }
}
