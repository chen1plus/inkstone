// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import LXAssemblyMaterials4Tests
import Shared
import Testing

@testable import LexiconAssembly

/// 狂打（Furious Typing）啟用時抑制原廠注音文（zhuyinwen）資料的行為測試。
/// 測試樣本（vanguardTextMap_test.txtMap）中，讀音「ㄋㄟ-ㄋㄟ」的唯一注音文
/// 條目為「ㄋㄟㄋㄟ」（type 10）。
///
/// - Important: 本檔之測試分兩類。第一類（兩支既有測試用例）以 `setOptions` **直接驅動 config**，
///   驗的是「旗標為真即抑制」這條下游語義；第二類（四態與熱鍵）**必須經 `syncPrefs()`**，
///   因為它們驗的正是「偏好 → 旗標」這條推導——直接寫 config 會使它們恆真而失去意義。
@Suite(.serialized)
struct LXFacadeFuriousZhuyinwenTests {
  // MARK: Internal

  @Test
  func testFactoryZhuyinwenPresentByDefault() throws {
    defer {
      LXAssembly.LXFacade.disconnectFactoryDictionary()
    }

    let instance = LXAssembly.LXFacade(isCHS: true)
    #expect(
      LXAssembly.LXFacade
        .connectToTestFactoryDictionary(textMapData: LXATestsData.textMapTestCoreLXData)
    )
    // 未啟用狂拼時，原廠注音文（ㄋㄟㄋㄟ）應照常供應。
    #expect(instance.unigramsFor(keyArray: Self.boobsKey).contains { $0.current == "ㄋㄟㄋㄟ" })
  }

  @Test
  func testFuriousTypingSuppressesFactoryZhuyinwen() throws {
    defer {
      LXAssembly.LXFacade.disconnectFactoryDictionary()
    }

    let instance = LXAssembly.LXFacade(isCHS: true)
    #expect(
      LXAssembly.LXFacade
        .connectToTestFactoryDictionary(textMapData: LXATestsData.textMapTestCoreLXData)
    )
    instance.setOptions { config in
      config.shouldSuppressFactoryZhuyinwenData = true
    }
    // 狂拼啟用時，來自原廠核心辭典（TextMapTrie）的注音文資料應被抑制。
    #expect(!instance.unigramsFor(keyArray: Self.boobsKey).contains { $0.current == "ㄋㄟㄋㄟ" })
  }

  /// 抑制旗標 ＝「注音狂打確實生效中」：磁帶與逐字選字（SCPC）下狂打不生效 ⇒ 不抑制；
  /// 其餘看注音狂打開關。中英混合輸入回退為純對照維度，不得影響期望式。
  /// 枚舉狂打開關 × 磁帶 × 逐字選字 × 中英混打共 16 種組合，逐組驗旗標與查詢結果。
  @Test
  func testZhuyinwenSuppressionTruthTableOverAllModes() throws {
    defer {
      LXAssembly.LXFacade.disconnectFactoryDictionary()
    }

    let instance = LXAssembly.LXFacade(isCHS: true)
    #expect(
      LXAssembly.LXFacade
        .connectToTestFactoryDictionary(textMapData: LXATestsData.textMapTestCoreLXData)
    )

    Self.withIsolatedPrefs {
      for furious4Zhuyin in [true, false] {
        for cassette in [true, false] {
          for scpc in [true, false] {
            for mixedAlnum in [true, false] {
              let prefs = PrefMgr.sharedSansDidSetOps
              prefs.furiousTypingEnabled4Zhuyin = furious4Zhuyin
              prefs.cassetteEnabled = cassette
              prefs.useSCPCTypingMode = scpc
              prefs.mixedAlphanumericalEnabled = mixedAlnum
              instance.syncPrefs()

              let expected = !cassette && !scpc && furious4Zhuyin
              let context = """
              狂注＝\(furious4Zhuyin)、磁帶＝\(cassette)、SCPC＝\(scpc)、混輸回退＝\(mixedAlnum)
              """
              #expect(
                instance.config.shouldSuppressFactoryZhuyinwenData == expected,
                "旗標不符：\(context)"
              )
              // 查詢層之斷言只在「原廠 TextMap 為現行辭典來源」時有意義：磁帶模式下
              // 查詢走磁帶辭典（本測試未載入任何磁帶）⇒ 該條於磁帶下恆為「查不到」，
              // 與本旗標無涉。
              guard !cassette else { continue }
              let hasZhuyinwen = instance.unigramsFor(keyArray: Self.boobsKey)
                .contains { $0.current == "ㄋㄟㄋㄟ" }
              #expect(hasZhuyinwen != expected, "查詢結果不符：\(context)")
            }
          }
        }
      }
    }
  }

  /// 注音狂打開關變更須在下一次 `syncPrefs()` 即反映至抑制旗標與查詢結果。
  @Test
  func testZhuyinwenSuppressionFollowsFuriousZhuyinToggleOnNextBeat() throws {
    defer {
      LXAssembly.LXFacade.disconnectFactoryDictionary()
    }

    let instance = LXAssembly.LXFacade(isCHS: true)
    #expect(
      LXAssembly.LXFacade
        .connectToTestFactoryDictionary(textMapData: LXATestsData.textMapTestCoreLXData)
    )

    Self.withIsolatedPrefs {
      let prefs = PrefMgr.sharedSansDidSetOps
      prefs.cassetteEnabled = false
      prefs.useSCPCTypingMode = false
      prefs.furiousTypingEnabled4Zhuyin = false
      instance.syncPrefs()
      #expect(!instance.config.shouldSuppressFactoryZhuyinwenData)
      #expect(instance.unigramsFor(keyArray: Self.boobsKey).contains { $0.current == "ㄋㄟㄋㄟ" })

      prefs.furiousTypingEnabled4Zhuyin = true
      instance.syncPrefs()
      #expect(instance.config.shouldSuppressFactoryZhuyinwenData)
      #expect(!instance.unigramsFor(keyArray: Self.boobsKey).contains { $0.current == "ㄋㄟㄋㄟ" })

      prefs.furiousTypingEnabled4Zhuyin = false
      instance.syncPrefs()
      #expect(!instance.config.shouldSuppressFactoryZhuyinwenData)
      #expect(instance.unigramsFor(keyArray: Self.boobsKey).contains { $0.current == "ㄋㄟㄋㄟ" })
    }
  }

  // MARK: Private

  private static let boobsKey: [String] = ["ㄋㄟ", "ㄋㄟ"]

  /// 於**隔離之偏好容器**內執行給定操作：換上一顆全新的記憶體容器、清空全部 `UserDef`
  /// （故各偏好回取出廠預設），事後還原原本的容器與旗標。
  ///
  /// 之所以必要：`PrefMgr.sharedSansDidSetOps` 之值即 `OSUtils.defaultsStore` 之內容
  /// （`@AppProperty` 之 get／set 逐次讀寫容器），若直接在主容器上寫入，會把測試值
  /// 留在共用容器內而汙染同行程之其他 suite（P253 之跨 suite 汙染即此型）。
  private static func withIsolatedPrefs(_ body: () throws -> ()) rethrows {
    let savedStore = OSUtils.defaultsStore
    let savedIsRunningUnitTests = OSUtils.isRunningUnitTests
    OSUtils.defaultsStore = InMemoryDefaultsStore()
    OSUtils.isRunningUnitTests = true
    UserDef.resetAll()
    defer {
      UserDef.resetAll()
      OSUtils.defaultsStore = savedStore
      OSUtils.isRunningUnitTests = savedIsRunningUnitTests
    }
    try body()
  }
}
