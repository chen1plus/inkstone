// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Homa
import LXAssemblyMaterials4Tests
import Shared
import Testing

import HomaSharedTestComponents
@testable import LexiconAssembly
@testable import LibVanguard
@testable import Tekkon

// 打字模式閘門層之測試（`typingMode` 之真值表 ＋ 狂打閘門之家族歸屬）。
//
// 此處只驗「閘門」，不驗任何狂打行為——後者見 `InputHandlerTests_FuriousZhuyin.swift`。

// MARK: - IH.TypingMode

extension LibVanguardTestsRoot.InputHandlerTests {
  /// 逐格走 `typingMode` 之真值表。
  ///
  /// 維度：狂打開關（2）× 逐字選字（2）× 磁帶（2）。磁帶優先於一切，故磁帶為真時其餘維度皆無關。
  @Test("IH-TypingMode-001 Typing mode truth table")
  func test_IH_TypingMode_001_TypingModeTruthTable() throws {
    guard let testHandler else {
      Issue.record("testHandler 為 nil。")
      return
    }
    let saved = (
      cassette: testHandler.prefs.cassetteEnabled,
      scpc: testHandler.prefs.useSCPCTypingMode,
      zhuyin: testHandler.prefs.furiousTypingEnabled4Zhuyin
    )
    defer {
      testHandler.prefs.cassetteEnabled = saved.cassette
      testHandler.prefs.useSCPCTypingMode = saved.scpc
      testHandler.prefs.furiousTypingEnabled4Zhuyin = saved.zhuyin
    }

    for zhuyinFurious in [true, false] {
      for scpc in [true, false] {
        for cassette in [true, false] {
          testHandler.prefs.cassetteEnabled = cassette
          testHandler.prefs.useSCPCTypingMode = scpc
          testHandler.prefs.furiousTypingEnabled4Zhuyin = zhuyinFurious

          let expected: TypingMode = if cassette {
            .cassette
          } else {
            (zhuyinFurious && !scpc) ? .zhuyinFuriousTyping : .bopomofoKeyblock
          }
          let context = "4Z=\(zhuyinFurious) scpc=\(scpc) cassette=\(cassette)"
          #expect(testHandler.typingMode == expected, "\(context)")
        }
      }
    }
  }

  /// `isFuriousTypingModeEffective` 須同時要求「factory 打字方法」與「狂注模式」。
  @Test("IH-TypingMode-002 Furious gate requires factory method and furious mode")
  func test_IH_TypingMode_002_FuriousGateRequiresFactoryMethodAndFuriousMode() throws {
    guard let testHandler else {
      Issue.record("testHandler 為 nil。")
      return
    }
    let saved = (
      cassette: testHandler.prefs.cassetteEnabled,
      scpc: testHandler.prefs.useSCPCTypingMode,
      zhuyin: testHandler.prefs.furiousTypingEnabled4Zhuyin
    )
    defer {
      testHandler.prefs.cassetteEnabled = saved.cassette
      testHandler.prefs.useSCPCTypingMode = saved.scpc
      testHandler.prefs.furiousTypingEnabled4Zhuyin = saved.zhuyin
      testHandler.currentTypingMethod = .factory
    }
    testHandler.prefs.cassetteEnabled = false
    testHandler.prefs.useSCPCTypingMode = false

    testHandler.prefs.furiousTypingEnabled4Zhuyin = true
    #expect(testHandler.isFuriousTypingModeEffective)
    #expect(testHandler.isZhuyinFuriousTypingModeEffective)

    testHandler.prefs.useSCPCTypingMode = true
    #expect(!testHandler.isFuriousTypingModeEffective)

    testHandler.prefs.useSCPCTypingMode = false
    testHandler.prefs.cassetteEnabled = true
    #expect(!testHandler.isFuriousTypingModeEffective)

    testHandler.prefs.cassetteEnabled = false
    testHandler.prefs.furiousTypingEnabled4Zhuyin = false
    #expect(!testHandler.isFuriousTypingModeEffective)

    testHandler.prefs.furiousTypingEnabled4Zhuyin = true
    testHandler.currentTypingMethod = .codePoint
    #expect(!testHandler.isFuriousTypingModeEffective)
  }

  /// 注音側新偏好之出廠預設為 `false` ⇒ `zhuyinFuriousTyping` 於正式情境不可達；
  /// 但該值一旦被手工觸及，其「前方待確認讀音」閘門仍成立——注拼槽內有未完成音節即成立。
  @Test("IH-TypingMode-003 Zhuyin furious is unreachable but pending gate works")
  func test_IH_TypingMode_003_ZhuyinFuriousIsUnreachableButPendingGateWorks() throws {
    guard let testHandler else {
      Issue.record("testHandler 為 nil。")
      return
    }
    let saved = (
      cassette: testHandler.prefs.cassetteEnabled,
      scpc: testHandler.prefs.useSCPCTypingMode,
      zhuyin: testHandler.prefs.furiousTypingEnabled4Zhuyin
    )
    defer {
      testHandler.prefs.cassetteEnabled = saved.cassette
      testHandler.prefs.useSCPCTypingMode = saved.scpc
      testHandler.prefs.furiousTypingEnabled4Zhuyin = saved.zhuyin
      testHandler.composer.clear()
    }
    // 出廠預設：`UserDef.kFuriousTypingEnabled4Zhuyin.dataType == .bool(false)`。
    if case let .bool(defaultValue) = UserDef.kFuriousTypingEnabled4Zhuyin.dataType {
      #expect(!defaultValue)
    } else {
      Issue.record("kFuriousTypingEnabled4Zhuyin 之 dataType 非 .bool。")
    }

    testHandler.prefs.cassetteEnabled = false
    testHandler.prefs.useSCPCTypingMode = false
    testHandler.composer.ensureParser(arrange: .ofDachen)
    testHandler.prefs.furiousTypingEnabled4Zhuyin = false
    // 出廠狀態下仍為注音鍵盤模式。
    #expect(testHandler.typingMode == .bopomofoKeyblock)

    // 手動開啟注音狂打（正式情境下唯一之觸及途徑：手改 defaults 或匯入配置包）：
    // `typingMode` 確實會回傳新值——此為**已知界線**，以斷言釘住而非隱藏。
    testHandler.prefs.furiousTypingEnabled4Zhuyin = true
    #expect(testHandler.typingMode == .zhuyinFuriousTyping)
    // 注拼槽內有未完成音節 ⇒ 前方待確認讀音成立、顯示源即該音節。
    testHandler.composer.receiveKey(fromString: "1") // ㄅ
    #expect(testHandler.hasFuriousFrontPending)
    #expect(testHandler.furiousFrontUnfinishedReading == "ㄅ")
    testHandler.prefs.furiousTypingEnabled4Zhuyin = false
  }

  /// `mixedAlnumZhuyinFuriousInEffect` ＝ 混打啟用 ∧ 狂注模式；兩者缺一即假。
  @Test("IH-TypingMode-004 Mixed-alnum furious gate is a conjunction")
  func test_IH_TypingMode_004_MixedAlnumFuriousGateIsAConjunction() throws {
    guard let testHandler else {
      Issue.record("testHandler 為 nil。")
      return
    }
    let saved = (
      mixed: testHandler.prefs.mixedAlphanumericalEnabled,
      scpc: testHandler.prefs.useSCPCTypingMode,
      zhuyin: testHandler.prefs.furiousTypingEnabled4Zhuyin
    )
    defer {
      testHandler.prefs.mixedAlphanumericalEnabled = saved.mixed
      testHandler.prefs.useSCPCTypingMode = saved.scpc
      testHandler.prefs.furiousTypingEnabled4Zhuyin = saved.zhuyin
    }
    testHandler.prefs.cassetteEnabled = false
    testHandler.prefs.useSCPCTypingMode = false

    for mixed in [true, false] {
      for furious in [true, false] {
        testHandler.prefs.mixedAlphanumericalEnabled = mixed
        testHandler.prefs.furiousTypingEnabled4Zhuyin = furious
        #expect(
          testHandler.mixedAlnumZhuyinFuriousInEffect == (mixed && furious),
          "mixed=\(mixed) furious=\(furious)"
        )
      }
    }
  }
}
