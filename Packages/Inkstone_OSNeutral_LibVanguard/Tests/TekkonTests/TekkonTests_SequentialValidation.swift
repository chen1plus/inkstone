// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

@testable import Tekkon
import Testing

// MARK: - TekkonTestsSequentialValidation

@MainActor
@Suite(.serialized)
struct TekkonTestsSequentialValidation {
  @Test("[Tekkon] RawKeyOrder_Dachen")
  func testDachenRawKeyOrder() async throws {
    // 標準大千排列（唯一支援之靜態排列）：逐鍵即為逐個注音，依序鍵入者恆應合格。
    let cases: [(Tekkon.MandarinParser, String, Bool)] = [
      (.ofDachen, "183", true), // ㄅㄚˇ
      (.ofDachen, "cl", true), // ㄏㄠ
      (.ofDachen, "1u,", true), // ㄅㄧㄝ
      (.ofDachen, "5j/ ", true), // ㄓㄨㄥ
      (.ofDachen, "xup6", true), // ㄌㄧㄣˊ
      (.ofDachen, "hl3", true), // ㄘㄠˇ
      (.ofDachen, "ll", true), // 同值之重複寫入不留痕跡、不構成違序
      (.ofDachen, "lc", false), // 先韻後聲：倒序
      (.ofDachen, "us", false), // 先介後聲：倒序
      (.ofDachen, "3u", false), // 聲調前置
      (.ofDachen, "44", false), // 僅聲調、不可唸
      (.ofDachen, "C", false), // 非該排列之按鍵
      (.ofDachen, "幹", false), // 非按鍵
      (.ofDachen, "", false), // 空序列
      (.ofDachen, " ", false), // 僅陰平
    ]
    for (parser, input, expected) in cases {
      let composer = Tekkon.Composer(arrange: parser)
      #expect(
        composer.isSequentiallyTypedRawKeyOrder(input) == expected,
        "\(parser) \"\(input)\" 應為 \(expected)"
      )
    }
  }

  /// 覆寫修正（以另一鍵改寫既有槽值）於預設模式下判不合格；`suffixOnly` 模式下放寬之。
  @Test("[Tekkon] RawKeyOrder_OverwriteCorrectionAndSuffixOnly")
  func testOverwriteCorrectionAndSuffixOnly() async throws {
    let cases: [(Tekkon.MandarinParser, String, Bool, Bool)] = [
      // 排列、鍵序、預設（嚴）期望、suffixOnly 期望
      (.ofDachen, "cl", true, true),
      (.ofDachen, "dcl", false, true), // ㄎ→ㄏ 以另一鍵覆寫修正
      (.ofDachen, "qn", false, true), // ㄆ→ㄙ 以另一鍵覆寫修正
      (.ofDachen, "cl34", false, true), // 聲調 ˇ→ˋ 以另一鍵覆寫
      (.ofDachen, "ll", true, true), // 同值重寫：無可觀測變化
      (.ofDachen, "lc", false, false), // 倒序：兩模式皆不合格
      (.ofDachen, "qq", true, true), // 同鍵重寫（ㄆ→ㄆ）：同值、無可觀測變化
      (.ofDachen, "qqq", true, true),
      (.ofDachen, "aa", true, true),
    ]
    for (parser, input, expectedStrict, expectedSuffixOnly) in cases {
      let composer = Tekkon.Composer(arrange: parser)
      #expect(
        composer.isSequentiallyTypedRawKeyOrder(input) == expectedStrict,
        "\(parser) \"\(input)\" 於預設模式應為 \(expectedStrict)"
      )
      #expect(
        composer.isSequentiallyTypedRawKeyOrder(input, suffixOnly: true) == expectedSuffixOnly,
        "\(parser) \"\(input)\" 於 suffixOnly 模式應為 \(expectedSuffixOnly)"
      )
    }
  }

  @Test("[Tekkon] RawKeyOrder_DoesNotMutateComposer")
  func testComposerIsNotMutated() async throws {
    var composer = Tekkon.Composer(arrange: .ofDachen)
    _ = composer.receiveSequence("hl3")
    var snapshotOfComposer = composer
    #expect(composer.isSequentiallyTypedRawKeyOrder("1u,"))
    #expect(composer == snapshotOfComposer)
    #expect(composer.isSequentiallyTypedRawKeyOrder("dcl", suffixOnly: true))
    #expect(composer == snapshotOfComposer)
    // 呼叫端之 CSVT 順序強制設定不應影響本 API 之判定（槽序由本 API 自行觀測）。
    composer.enforceCSVTOrdering = true
    snapshotOfComposer.enforceCSVTOrdering = true
    #expect(composer.isSequentiallyTypedRawKeyOrder("dcl", suffixOnly: true))
    #expect(composer == snapshotOfComposer)
  }
}
