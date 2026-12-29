// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// 通知飄窗配色外觀移除後之偏好鍵遷移測試：通知已改用系統通知中心，舊鍵不再有作用。

import Foundation
@testable import Shared
import Testing

@Suite("通知飄窗配色外觀移除之鍵遷移")
struct PrefMgrNotifyUIColorSchemeRemovalMigrationTests {
  // MARK: Internal

  @Test("舊通知飄窗配色偏好被清除")
  func legacyNotifyUIColorSchemeKeyIsPurged() {
    withCleanDefaults { defaults in
      defaults.set(-1, forKey: "OverrideNotifyUIColorScheme")
      let prefs = PrefMgr(store: defaults)
      prefs.fixOddPreferencesCore()
      #expect(defaults.object(forKey: "OverrideNotifyUIColorScheme") == nil)
    }
  }

  // MARK: Private

  private func withCleanDefaults(_ body: (InMemoryDefaultsStore) -> ()) {
    body(InMemoryDefaultsStore())
  }
}
