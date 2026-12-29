// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// 日文功能移除後之偏好鍵遷移測試：JIS 英數鍵通知、Shift 側同步偏好更名、JIS 漢字轉換模式退場。

import Foundation
@testable import Shared
import Testing

@Suite("日文功能移除之鍵遷移")
struct PrefMgrJapaneseRemovalMigrationTests {
  // MARK: Internal

  @Test("舊 Eisu 通知偏好被清除")
  func legacyEisuNotificationKeyIsPurged() {
    withCleanDefaults { defaults in
      defaults.set(false, forKey: "ShowNotificationsWhenTogglingEisu")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "ShowNotificationsWhenTogglingEisu") == nil)
    }
  }

  @Test("舊假名音節抑制偏好被清除")
  func legacyKanaSuppressionKeyIsPurged() {
    withCleanDefaults { defaults in
      defaults.set(true, forKey: "SuppressFactoryUnigramsOfKanaSyllables")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "SuppressFactoryUnigramsOfKanaSyllables") == nil)
    }
  }

  @Test("Shift/Eisu 同步偏好更名後承接舊值，且冪等")
  func legacyShiftEisuTogglePreferenceIsMigrated() {
    withCleanDefaults { defaults in
      defaults.set(false, forKey: "ShiftEisuToggleOffTogetherWithCapsLock")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(!prefs.shiftToggleOffTogetherWithCapsLock)
      #expect(defaults.object(forKey: "ShiftEisuToggleOffTogetherWithCapsLock") == nil)
      #expect(defaults.object(forKey: UserDef.kShiftToggleOffTogetherWithCapsLock.rawValue) as? Bool == false)
      let afterFirst = defaults.sortedKeys
      prefs.fixOddPreferencesCore()
      #expect(defaults.sortedKeys == afterFirst)
      #expect(!prefs.shiftToggleOffTogetherWithCapsLock)
    }
  }

  @Test("新同步偏好鍵沿用出廠預設值 true")
  func newShiftTogglePreferenceDefaultsToOn() {
    withCleanDefaults { defaults in
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(prefs.shiftToggleOffTogetherWithCapsLock)
    }
  }

  @Test("已選用日文介面的舊偏好被清除，其他介面語言不受影響")
  func legacyJapaneseInterfaceLanguagePreferenceIsCleared() {
    for legacyTag in ["ja", "ja-JP"] {
      withCleanDefaults { defaults in
        defaults.set([legacyTag], forKey: UserDef.kAppleLanguages.rawValue)
        let prefs = PrefMgr(store: defaults)
        prefs.fixOddPreferencesCore()
        #expect(defaults.object(forKey: UserDef.kAppleLanguages.rawValue) == nil)
      }
    }
    withCleanDefaults { defaults in
      defaults.set(["zh-Hant"], forKey: UserDef.kAppleLanguages.rawValue)
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(defaults.stringArray(forKey: UserDef.kAppleLanguages.rawValue) == ["zh-Hant"])
    }
  }

  @Test("舊康熙/JIS 兩個布林：只承接康熙，JIS 不再有對應模式")
  func legacyKanjiConversionBooleansOnlyHonorKangXi() {
    let cases: [(kangXi: Bool, jis: Bool, expected: Int)] = [
      (true, false, 1),
      (true, true, 1),
      (false, true, 0),
      (false, false, 0),
    ]
    for entry in cases {
      withCleanDefaults { defaults in
        defaults.set(entry.kangXi, forKey: "ChineseConversionEnabled")
        defaults.set(entry.jis, forKey: "ShiftJISShinjitaiOutputEnabled")
        let prefs = PrefMgr(store: defaults)
        prefs.fixOddPreferencesCore()
        #expect(prefs.kanjiConversionPreferences == entry.expected, "\(entry)")
        #expect(defaults.object(forKey: "ChineseConversionEnabled") == nil)
        #expect(defaults.object(forKey: "ShiftJISShinjitaiOutputEnabled") == nil)
      }
    }
  }

  @Test("已儲存的 JIS 枚舉值 2 歸零，康熙值 1 保留")
  func storedJISModeValueFallsBackToModernTraditional() {
    withCleanDefaults { defaults in
      let prefs = PrefMgr(store: defaults)
      defaults.set(2, forKey: UserDef.kKanjiConversionPreferences.rawValue)
      prefs.fixOddPreferencesCore()
      #expect(prefs.kanjiConversionPreferences == 0)
      defaults.set(1, forKey: UserDef.kKanjiConversionPreferences.rawValue)
      prefs.fixOddPreferencesCore()
      #expect(prefs.kanjiConversionPreferences == 1)
    }
  }

  @Test("漢字轉換偏好值域只剩 0…1")
  func kanjiConversionValidRangeHasNoJISSlot() {
    #expect(UserDef.kKanjiConversionPreferences.validNumeralValueRange == 0 ... 1)
  }

  // MARK: Private

  private func withCleanDefaults(_ body: (InMemoryDefaultsStore) -> ()) {
    body(InMemoryDefaultsStore())
  }
}
