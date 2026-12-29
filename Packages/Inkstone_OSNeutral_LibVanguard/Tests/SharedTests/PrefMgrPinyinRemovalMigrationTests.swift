// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// 拼音／雙拼設定移除後之鍵遷移測試。
//
// 舊版曾把狂打開關一分為二：`"FuriousTypingEnabled"` → `"FuriousTypingEnabled4Pinyin"`
// ＋ `"FuriousTypingEnabled4Zhuyin"`。拼音側與雙拼整組移除後，這些舊鍵一律清除，
// 注音側不再承接任何舊值、亦不被遷移碼覆寫。
//
// 非大千注音排列亦已整組移除：舊版排列偏好鍵 `"KeyboardParser"` 與
// `"KeyboardParser4Zhuyin"` 一律清除，不再有 pref 承接（無論值是否 < 100）。
// 引擎一律選用標準大千排列之行為（`Tekkon.Composer.parser == .ofDachen`）由 TekkonTests 驗證；
// 本套件只依賴 Shared，故僅管偏好層。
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
      defaults.set(1, forKey: "KeyboardParser4Zhuyin")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      let afterFirst = defaults.sortedKeys
      prefs.fixOddPreferencesCore()
      #expect(defaults.sortedKeys == afterFirst)
      #expect(afterFirst.count == defaults.sortedKeys.count)
    }
  }

  @Test("④ 舊排列偏好鍵一律清除，不遷入任何 pref，亦無對應偏好項")
  func legacyKeyboardParserKeysArePurgedFromUserDefaults() {
    // 舊注音系之單一快取鍵（含 `< 100` 之動態排列值，如 1＝倚天傳統）：直接清除。
    withCleanDefaults { defaults in
      defaults.set(1, forKey: "KeyboardParser")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "KeyboardParser") == nil)
      // 舊鍵已無對應 pref：`UserDef.allCases` 不得再含任何排列偏好鍵。
      #expect(!UserDef.allCases.map(\.rawValue).contains("KeyboardParser"))
      #expect(!UserDef.allCases.map(\.rawValue).contains("KeyboardParser4Zhuyin"))
    }
    // 現行注音排列鍵（值 1＝倚天傳統）：一併清除，不拘其值。
    withCleanDefaults { defaults in
      let prefs = PrefMgr(store: defaults)
      defaults.set(1, forKey: "KeyboardParser4Zhuyin")
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "KeyboardParser4Zhuyin") == nil)
    }
    // 舊拼音／雙拼系之值（>= 100）：同樣清除。
    withCleanDefaults { defaults in
      let prefs = PrefMgr(store: defaults)
      defaults.set(1, forKey: "KeyboardParser4Zhuyin")
      defaults.set(120, forKey: "KeyboardParser")
      defaults.set(120, forKey: "KeyboardParser4Pinyin")
      defaults.set(121, forKey: "KeyboardParser4Dualpin")
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "KeyboardParser4Zhuyin") == nil)
      #expect(defaults.object(forKey: "KeyboardParser") == nil)
      #expect(defaults.object(forKey: "KeyboardParser4Pinyin") == nil)
      #expect(defaults.object(forKey: "KeyboardParser4Dualpin") == nil)
    }
    // 乾淨的容器跑過遷移後：不得再有任何鍵可讀出排列值（預設即大千），
    // 且 `PrefMgr` 不再暴露任何排列 pref（`keyboardParser` / `keyboardParser4Zhuyin` 皆已刪除）。
    withCleanDefaults { defaults in
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "KeyboardParser") == nil)
      #expect(defaults.object(forKey: "KeyboardParser4Zhuyin") == nil)
      let prefNames = Mirror(reflecting: prefs).children.compactMap(\.label)
      #expect(!prefNames.contains("keyboardParser"))
      #expect(!prefNames.contains("keyboardParser4Zhuyin"))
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

      // ④ 段三（已改）：排列偏好鍵一律清除，不再遷入任何槽位。
      #expect(defaults.object(forKey: "KeyboardParser") == nil)

      // ⑤ 段四：康熙／JIS 兩布林 → 漢字轉換枚舉（(true, false) → 1），舊鍵已清。
      #expect(prefs.kanjiConversionPreferences == 1)
      #expect(defaults.object(forKey: "ChineseConversionEnabled") == nil)
      #expect(defaults.object(forKey: "ShiftJISShinjitaiOutputEnabled") == nil)

      // ⑤ 段五：半形標點熱鍵 pref 更名，舊鍵已清。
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
