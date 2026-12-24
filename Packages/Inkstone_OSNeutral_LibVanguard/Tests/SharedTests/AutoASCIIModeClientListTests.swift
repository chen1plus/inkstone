// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
@testable import Shared
import Testing

private enum ASCIITestFixture {
  static let listed = "com.apple.Terminal"
  static let slack = "com.tinyspeck.slackmacgap"
  static let safari = "com.apple.Safari"
}

@Suite("切換到指定 App 自動英文模式：清單與偏好")
private struct AutoASCIIModeClientListTests {
  @Test("normalize 去除空白、空行、重複並排序")
  func normalizeTrimsDropsEmptyAndDeduplicates() {
    let result = AutoASCIIModeClientList.normalize([
      " com.apple.Terminal ",
      "",
      "\n",
      ASCIITestFixture.slack,
      "com.apple.Terminal"
    ])
    #expect(result == [ASCIITestFixture.listed, ASCIITestFixture.slack])
  }

  @Test("adding 支援多行貼上並正規化；removing 移除指定項目")
  func addingAndRemoving() {
    let added = AutoASCIIModeClientList.adding(
      ["com.example.a\ncom.example.b", "com.example.a", "  "],
      to: ["com.example.c"]
    )
    #expect(added == ["com.example.a", "com.example.b", "com.example.c"])
    let removed = AutoASCIIModeClientList.removing(["com.example.b"], from: added)
    #expect(removed == ["com.example.a", "com.example.c"])
  }

  @Test("toggled 切換單一識別碼之在列與否")
  func toggledUpdatesMembership() {
    let first = AutoASCIIModeClientList.toggled("com.example.x", in: [])
    #expect(first.isNowIncluded)
    #expect(first.list == ["com.example.x"])
    let second = AutoASCIIModeClientList.toggled("com.example.x", in: first.list)
    #expect(!second.isNowIncluded)
    #expect(second.list.isEmpty)
  }

  @Test("shouldAutoSwitchToASCIIMode 之閘門條件")
  func shouldAutoSwitchGates() {
    let list = [ASCIITestFixture.listed]
    let term = ASCIITestFixture.listed
    let browser = ASCIITestFixture.safari
    #expect(AutoASCIIModeClientList.shouldAutoSwitchToASCIIMode(
      clientBundleIdentifier: term,
      isServingIMEItself: false,
      enabled: true,
      clientList: list
    ))
    #expect(!AutoASCIIModeClientList.shouldAutoSwitchToASCIIMode(
      clientBundleIdentifier: term,
      isServingIMEItself: false,
      enabled: false,
      clientList: list
    ))
    #expect(!AutoASCIIModeClientList.shouldAutoSwitchToASCIIMode(
      clientBundleIdentifier: browser,
      isServingIMEItself: false,
      enabled: true,
      clientList: list
    ))
    #expect(!AutoASCIIModeClientList.shouldAutoSwitchToASCIIMode(
      clientBundleIdentifier: term,
      isServingIMEItself: true,
      enabled: true,
      clientList: list
    ))
    #expect(!AutoASCIIModeClientList.shouldAutoSwitchToASCIIMode(
      clientBundleIdentifier: "",
      isServingIMEItself: false,
      enabled: true,
      clientList: [""]
    ))
  }

  @Test("新偏好預設關閉／空清單，且綁定注入之儲存容器")
  func prefsDefaultsAndStoreBinding() {
    let store = InMemoryDefaultsStore()
    let prefs = PrefMgr(store: store)
    #expect(!prefs.autoSwitchToASCIIModeForSpecifiedClients)
    #expect(prefs.autoASCIIModeClients.isEmpty)

    prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    prefs.autoASCIIModeClients = [ASCIITestFixture.listed]
    #expect(prefs.autoSwitchToASCIIModeForSpecifiedClients)
    #expect(prefs.autoASCIIModeClients == [ASCIITestFixture.listed])
    let stored = store.object(forKey: UserDef.kAutoASCIIModeClients.rawValue) as? [String]
    #expect(stored == [ASCIITestFixture.listed])
    let otherPrefs = PrefMgr(store: InMemoryDefaultsStore())
    #expect(otherPrefs.autoASCIIModeClients.isEmpty)
    #expect(!otherPrefs.autoSwitchToASCIIModeForSpecifiedClients)
  }

  @Test("選單勾選狀態須同時看母開關與清單成員")
  func menuItemCheckedReflectsMainSwitchAndList() {
    let list = [ASCIITestFixture.listed]
    #expect(AutoASCIIModeClientList.menuItemIsChecked(
      enabled: true, clientList: list, clientBundleIdentifier: ASCIITestFixture.listed
    ))
    #expect(!AutoASCIIModeClientList.menuItemIsChecked(
      enabled: false, clientList: list, clientBundleIdentifier: ASCIITestFixture.listed
    ))
    #expect(!AutoASCIIModeClientList.menuItemIsChecked(
      enabled: true, clientList: list, clientBundleIdentifier: ASCIITestFixture.safari
    ))
  }

  @Test("選單點擊：母開關關閉時先開啟母開關而非誤刪清單；已生效時才移出清單")
  func toggledForMenuSemantics() {
    let term = ASCIITestFixture.listed
    // 母開關關閉但 App 已在清單：點擊應開啟母開關、保留清單，並立即生效。
    let fromSwitchOff = AutoASCIIModeClientList.toggledForMenu(
      enabled: false, clientList: [term], clientBundleIdentifier: term
    )
    #expect(fromSwitchOff.enabled)
    #expect(fromSwitchOff.clientList == [term])
    #expect(fromSwitchOff.isNowActive)

    // 已生效（母開關開且 App 在列）：點擊移出清單。
    let fromActive = AutoASCIIModeClientList.toggledForMenu(
      enabled: true, clientList: [term], clientBundleIdentifier: term
    )
    #expect(fromActive.enabled)
    #expect(fromActive.clientList.isEmpty)
    #expect(!fromActive.isNowActive)

    // 母開關開但 App 不在列：加入清單並生效。
    let fromUnlisted = AutoASCIIModeClientList.toggledForMenu(
      enabled: true, clientList: [], clientBundleIdentifier: term
    )
    #expect(fromUnlisted.enabled)
    #expect(fromUnlisted.clientList == [term])
    #expect(fromUnlisted.isNowActive)
  }
}
