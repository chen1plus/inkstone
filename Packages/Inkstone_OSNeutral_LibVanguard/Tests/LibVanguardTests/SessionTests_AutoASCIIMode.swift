// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import Shared
import Testing

@testable import LibVanguard

// 切換到指定 App 自動進入英數（英文）模式。

extension LibVanguardTestsRoot.InputHandlerTests.Session {
  @Test("SS-AutoASCII-001 啟用時清單內客體自動進入英數模式，清單外客體不受影響")
  func test_AutoASCII_ListedClientEntersASCIIModeOnActivation() throws {
    let env = try #require(testEnv)
    let bundleListed = "com.inkstone.tests.autoascii.listed.\(UUID().uuidString)"
    let bundleUnlisted = "com.inkstone.tests.autoascii.unlisted.\(UUID().uuidString)"
    defer {
      InputSession.isASCIIModeForEachClient[bundleListed] = nil
      InputSession.isASCIIModeForEachClient[bundleUnlisted] = nil
      InputSession.isASCIIModeForAllClients = false
    }
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleListed]

    // 切換至清單內 App（完整 activation 路徑）。
    testClientProxy.mockBundleIdentifier = bundleListed
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()
    #expect(testSession.isASCIIMode)
    #expect(testSession.clientBundleIdentifier == bundleListed)

    // 使用者在該 App 內手動切回中文後，同一次啟用（快速路徑）不得強行蓋掉使用者選擇。
    testSession.isASCIIMode = false
    testSession.performServerActivation()
    #expect(!testSession.isASCIIMode, "同一 session 的快速路徑重複啟用不應強制切回英文")

    // 切換至清單外 App：沿用其自身的英數狀態（預設為中文）。
    testClientProxy.mockBundleIdentifier = bundleUnlisted
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()
    #expect(testSession.clientBundleIdentifier == bundleUnlisted)
    #expect(!testSession.isASCIIMode)

    // 再次切回清單內 App：完整 activation 再次自動開啟英數模式。
    testClientProxy.mockBundleIdentifier = bundleListed
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()
    #expect(testSession.isASCIIMode)
  }

  @Test("SS-AutoASCII-002 功能總開關關閉時清單不生效，且 overrideKeyboard 套用英數排列")
  func test_AutoASCII_FeatureToggleAndKeyboardLayout() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.layout.\(UUID().uuidString)"
    defer {
      InputSession.isASCIIModeForEachClient[bundleID] = nil
      InputSession.isASCIIModeForAllClients = false
    }
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.host.isDynamicBasicKeyboardLayoutEnabled = { true }
    env.prefs.basicKeyboardLayout = "com.apple.keylayout.ZhuyinBopomofo"
    env.prefs.alphanumericalKeyboardLayout = "com.apple.keylayout.ABC"
    env.prefs.autoASCIIModeClients = [bundleID]

    // 母開關預設關閉：即使客體在清單中也不切換。
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testClientProxy.mockBundleIdentifier = bundleID
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()
    #expect(!testSession.isASCIIMode)

    // 打開母開關：切入該客體時進入英數模式，並對客體套用英數鍵盤排列。
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()
    #expect(testSession.isASCIIMode)
    #expect(testClientProxy.overriddenKeyboardLayouts.last == "com.apple.keylayout.ABC")
  }

  @Test("SS-AutoASCII-003 服務墨硯自身時不套用自動英文")
  func test_AutoASCII_ServingIMEItselfSkipped() throws {
    let env = try #require(testEnv)
    let bundleID = Bundle.main.bundleIdentifier ?? "com.inkstone.tests.autoascii.self"
    defer {
      InputSession.isASCIIModeForEachClient[bundleID] = nil
    }
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    testSession.isServingIMEItself = true
    testSession.clientBundleIdentifier = bundleID
    testSession.isASCIIMode = false

    testSession.applyAutoASCIIModeOnActivation()
    #expect(!testSession.isASCIIMode)
    testSession.isServingIMEItself = false
  }
}
