// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// 拼音／雙拼設定移除後之鍵遷移測試。
//
// 舊版曾把狂打開關一分為二：`"FuriousTypingEnabled"` → `"FuriousTypingEnabled4Pinyin"`
// ＋ `"FuriousTypingEnabled4Zhuyin"`。拼音側與雙拼整組移除後，這些舊鍵一律清除，
// 注音側不再承接任何舊值、亦不被遷移碼覆寫。
//
// - Important: 被測之 `migrateDeprecatedSettings()` 與 `@AppProperty` 之讀寫現皆以
//   `OSUtils.defaultsStore` 為據（見 `PrefMgr_Core.swift`），故兩者天然落在同一個 domain，
//   無須再強制 `OSUtils.isRunningUnitTests` 之真偽，亦不再碰觸 `UserDefaults.standard`。
// - Important: `migrateDeprecatedSettings()` 為 `private`，唯一入口是 `fixOddPreferencesCore()`。
//   該函式於每次 `InputSession.activateServer()` 執行，故**冪等**是硬性要求（測試 ③）。
// - Note: `@AppProperty` 之 `init` 會自我註冊出廠預設值。
//   故凡「先壓成非預設值、再驗證遷移把它改回來」之斷言，都必須在**建立 `PrefMgr()` 之後**
//   才壓值——否則測到的是註冊、不是遷移。

import Foundation
@testable import Shared
import Testing

@Suite("拼音設定移除之鍵遷移")
struct PrefMgrPinyinRemovalMigrationTests {
  // MARK: Internal

  @Test("① 舊版狂打鍵一律清除，注音側不承接舊值、亦不被覆寫")
  func legacyFuriousKeysAreRemovedWithoutTouchingZhuyin() {
    withCleanDefaults { defaults in
      defaults.set(true, forKey: "FuriousTypingEnabled")
      defaults.set(true, forKey: "FuriousTypingEnabled4Pinyin")
      let prefs = PrefMgr(store: defaults)
      // 建立之後才壓成 true ⇒ 若最終仍為 true，是遷移碼沒動它，而非註冊。
      defaults.set(true, forKey: UserDef.kFuriousTypingEnabled4Zhuyin.rawValue)
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "FuriousTypingEnabled") == nil)
      #expect(defaults.object(forKey: "FuriousTypingEnabled4Pinyin") == nil)
      #expect(prefs.furiousTypingEnabled4Zhuyin)
    }
  }

  @Test("② 所有已移除之拼音／雙拼鍵一律清除")
  func allRemovedPinyinKeysArePurged() {
    withCleanDefaults { defaults in
      Self.removedPinyinKeys.forEach { key, value in
        defaults.set(value, forKey: key)
      }
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      Self.removedPinyinKeys.keys.sorted().forEach { key in
        #expect(defaults.object(forKey: key) == nil, "殘留：\(key)")
      }
    }
  }

  @Test("③ 冪等：連跑兩次之結果相同")
  func migrationIsIdempotent() {
    withCleanDefaults { defaults in
      Self.removedPinyinKeys.forEach { key, value in
        defaults.set(value, forKey: key)
      }
      defaults.set(5, forKey: "KeyboardParser")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      let afterFirst = defaults.sortedKeys
      prefs.fixOddPreferencesCore()
      #expect(defaults.sortedKeys == afterFirst)
    }
  }

  @Test("④ KeyboardParser 舊值：<100 遷入注音槽位，>=100 忽略，舊鍵皆清除")
  func legacyKeyboardParserMigration() {
    // 注音系之舊值（< 100）遷入注音槽位。
    withCleanDefaults { defaults in
      defaults.set(5, forKey: "KeyboardParser")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(prefs.keyboardParser4Zhuyin == 5)
      #expect(prefs.keyboardParser == 5)
      #expect(defaults.object(forKey: "KeyboardParser") == nil)
    }
    // 拼音／雙拼系之舊值（>= 100）一律忽略，注音槽位維持原值，舊鍵仍清除。
    withCleanDefaults { defaults in
      let prefs = PrefMgr(store: defaults)
      defaults.set(2, forKey: UserDef.kKeyboardParser4Zhuyin.rawValue)
      defaults.set(120, forKey: "KeyboardParser")
      defaults.set(120, forKey: "KeyboardParser4Pinyin")
      defaults.set(121, forKey: "KeyboardParser4Dualpin")
      prefs.fixOddPreferencesCore()
      #expect(prefs.keyboardParser4Zhuyin == 2)
      #expect(defaults.object(forKey: "KeyboardParser") == nil)
      #expect(defaults.object(forKey: "KeyboardParser4Pinyin") == nil)
      #expect(defaults.object(forKey: "KeyboardParser4Dualpin") == nil)
    }
  }

  @Test("⑤ 遷移不影響既有之五段舊遷移")
  func migrationDoesNotDisturbTheOlderSegments() {
    withCleanDefaults { defaults in
      // 本段（拼音移除）之輸入。
      defaults.set(true, forKey: "FuriousTypingEnabled")
      defaults.set(true, forKey: "FuriousTypingEnabled4Pinyin")
      // 既有五段之輸入。
      defaults.set(true, forKey: "UseJKtoMoveCompositorCursorInCandidateState")
      defaults.set(false, forKey: "UseHLtoMoveCompositorCursorInCandidateState")
      defaults.set(false, forKey: "ChooseCandidateUsingSpace")
      defaults.set(0, forKey: "KeyboardParser") // < 100 ⇒ 注音系
      defaults.set(true, forKey: "ChineseConversionEnabled")
      defaults.set(false, forKey: "ShiftJISShinjitaiOutputEnabled")
      defaults.set(false, forKey: "UsingHotKeyHalfWidthASCII")

      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()

      // ① 本案：舊狂打鍵清除，注音側維持出廠預設 false。
      #expect(!prefs.furiousTypingEnabled4Zhuyin)
      #expect(defaults.object(forKey: "FuriousTypingEnabled") == nil)
      #expect(defaults.object(forKey: "FuriousTypingEnabled4Pinyin") == nil)

      // ② 段一：JK/HL 選字窗行為（(true, false) → 1），舊鍵已清。
      #expect(prefs.candidateStateJKHLBehavior == 1)
      #expect(defaults.object(forKey: "UseJKtoMoveCompositorCursorInCandidateState") == nil)
      #expect(defaults.object(forKey: "UseHLtoMoveCompositorCursorInCandidateState") == nil)

      // ③ 段二：Space 鍵對內文組字區之行為（舊 Bool → 新 Int），舊鍵已清。
      #expect(prefs.spaceKeyBehaviorAgainstICB == 0)
      #expect(defaults.object(forKey: "ChooseCandidateUsingSpace") == nil)

      // ④ 段三：單一 KeyboardParser → 注音槽位（< 100 ⇒ 注音側），舊鍵已清。
      #expect(prefs.keyboardParser4Zhuyin == 0)
      #expect(defaults.object(forKey: "KeyboardParser") == nil)

      // ⑤ 段四：康熙／JIS 兩布林 → 漢字轉換枚舉（(true, false) → 1），舊鍵已清。
      #expect(prefs.kanjiConversionPreferences == 1)
      #expect(defaults.object(forKey: "ChineseConversionEnabled") == nil)
      #expect(defaults.object(forKey: "ShiftJISShinjitaiOutputEnabled") == nil)

      // ⑥ 段五：半形標點熱鍵 pref 更名，舊鍵已清。
      #expect(!prefs.usingHotKeyHalfWidthPunctuation)
      #expect(defaults.object(forKey: "UsingHotKeyHalfWidthASCII") == nil)
    }
  }

  // MARK: Private

  /// 拼音／雙拼整組移除時作廢的儲存鍵及其代表性舊值。
  private static let removedPinyinKeys: [String: Any] = [
    "FuriousTypingEnabled": true,
    "FuriousTypingEnabled4Pinyin": true,
    "KeyboardParser4Pinyin": 120,
    "KeyboardParser4Dualpin": 121,
    "PinyinTypingEnabled": true,
    "DualpinEnabledForPinyinTyping": true,
    "DualpinSchemaJSON": "{}",
    "ShowHanyuPinyinInCompositionBuffer": true,
    "InlineDumpPinyinInLieuOfZhuyin": true,
    "UsingHotKeyPinyinZhuyinTypingSwitch": true,
  ]

  /// 於**全新的記憶體容器**內執行：容器不觸及磁碟、不跨行程，故無須清理或還原任何鍵，
  /// 亦不存在「跨測試共用之 `UserDefaults.standard`」所導致的輸出鍵殘留問題。
  private func withCleanDefaults(_ body: (InMemoryDefaultsStore) -> ()) {
    // 每一測試用例各得一份全新的記憶體容器，且**不**經行程級全域：
    // 偏好管理器直接綁定該容器，故用例之間、套房之間皆無共享狀態。
    body(InMemoryDefaultsStore())
  }
}
