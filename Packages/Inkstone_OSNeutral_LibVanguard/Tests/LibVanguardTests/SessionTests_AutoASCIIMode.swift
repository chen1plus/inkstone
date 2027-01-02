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

  @Test("SS-AutoASCII-004 母開關先開後關或移出清單時，還原被自動改寫前的客體英數狀態")
  func test_AutoASCII_RestoresOriginalStateOnFeatureToggleOffOrRemoval() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.restore.\(UUID().uuidString)"
    defer {
      InputSession.isASCIIModeForEachClient[bundleID] = nil
    }
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    InputSession.isASCIIModeForEachClient[bundleID] = false
    testSession.clientBundleIdentifier = bundleID

    // 自動模式開啟 → 進入英數。
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)

    // 關閉母開關 → 還原原本的 false（中文）。
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(!testSession.isASCIIMode)
    #expect(InputSession.isASCIIModeForEachClient[bundleID] == false)

    // 重新開啟母開關再切入 → 又變成英數；接著只把 App 移出清單（母開關仍開）→ 亦應還原。
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)
    env.prefs.autoASCIIModeClients = []
    testSession.applyAutoASCIIModeOnActivation()
    #expect(!testSession.isASCIIMode)
    #expect(InputSession.isASCIIModeForEachClient[bundleID] == false)
  }

  @Test("SS-AutoASCII-005 原本就是英數模式的客體，功能關閉時不會被誤改回中文")
  func test_AutoASCII_DoesNotRevertPreExistingASCIIState() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.preexisting.\(UUID().uuidString)"
    defer {
      InputSession.isASCIIModeForEachClient[bundleID] = nil
    }
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    InputSession.isASCIIModeForEachClient[bundleID] = true
    testSession.clientBundleIdentifier = bundleID

    testSession.applyAutoASCIIModeOnActivation()
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)
  }

  @Test("SS-AutoASCII-006 跨客體共用英數狀態（share = true）路徑的套用與還原")
  func test_AutoASCII_SharedASCIIModeApplyAndRestore() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.shared.\(UUID().uuidString)"
    let savedGlobal = InputSession.isASCIIModeForAllClients
    defer {
      InputSession.isASCIIModeForAllClients = savedGlobal
    }
    InputSession.isASCIIModeForAllClients = false
    env.prefs.shareAlphanumericalModeStatusAcrossClients = true
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    testSession.clientBundleIdentifier = bundleID

    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)
    #expect(InputSession.isASCIIModeForAllClients)

    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(!testSession.isASCIIMode)
    #expect(!InputSession.isASCIIModeForAllClients)
    // 共用旗標的還原應只消費一次，不影響之後手動切換。
    InputSession.isASCIIModeForAllClients = true
    testSession.applyAutoASCIIModeOnActivation()
    #expect(InputSession.isASCIIModeForAllClients)
  }

  @Test("SS-AutoASCII-007 自動英文後使用者手動切回英文，關功能時不會被還原成中文")
  func test_AutoASCII_ManualSetterInvalidatesPerClientRecord() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.manual.\(UUID().uuidString)"
    defer {
      InputSession.isASCIIModeForEachClient[bundleID] = nil
    }
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    InputSession.isASCIIModeForEachClient[bundleID] = false
    testSession.clientBundleIdentifier = bundleID

    // 自動切英文 → 記下原值 false。
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)

    // 使用者按 Shift 切回中文、再按 Shift 切回英文（最後明確選擇為英文）。
    testSession.isASCIIMode = false
    testSession.isASCIIMode = true

    // 關閉母開關後再 activation：不得把使用者的英文選擇還原成中文。
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)
    #expect(InputSession.isASCIIModeForEachClient[bundleID] == true)
  }

  @Test("SS-AutoASCII-008 共用模式下使用者手動切換使共用追蹤紀錄失效")
  func test_AutoASCII_ManualSetterInvalidatesSharedRecord() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.manualshared.\(UUID().uuidString)"
    let savedGlobal = InputSession.isASCIIModeForAllClients
    defer {
      InputSession.isASCIIModeForAllClients = savedGlobal
    }
    InputSession.isASCIIModeForAllClients = false
    env.prefs.shareAlphanumericalModeStatusAcrossClients = true
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    testSession.clientBundleIdentifier = bundleID

    testSession.applyAutoASCIIModeOnActivation()
    #expect(InputSession.isASCIIModeForAllClients)

    // 使用者手動再切回英文（切換 setter）。
    testSession.isASCIIMode = false
    testSession.isASCIIMode = true

    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(InputSession.isASCIIModeForAllClients)
  }

  @Test("SS-AutoASCII-009 套用後切換共用選項，還原時不會留下 per-client 孤兒紀錄")
  func test_AutoASCII_RollbackIndependentOfCurrentShareFlag() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.flipshare.\(UUID().uuidString)"
    let savedGlobal = InputSession.isASCIIModeForAllClients
    defer {
      InputSession.isASCIIModeForEachClient[bundleID] = nil
      InputSession.isASCIIModeForAllClients = savedGlobal
    }
    InputSession.isASCIIModeForAllClients = false
    InputSession.isASCIIModeForEachClient[bundleID] = false

    // 以 share = false 自動套用（寫入 per-client 桶）。
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [bundleID]
    testSession.clientBundleIdentifier = bundleID
    testSession.applyAutoASCIIModeOnActivation()
    #expect(InputSession.isASCIIModeForEachClient[bundleID] == true)

    // 使用者切換為共用模式（share = true），之後關閉母開關：per-client 原值仍須被還原。
    env.prefs.shareAlphanumericalModeStatusAcrossClients = true
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(InputSession.isASCIIModeForEachClient[bundleID] == false)
  }

  @Test("SS-AutoASCII-010 共用模式下清單外客體啟用時沿用共用英數狀態，不還原原值")
  func test_AutoASCII_UnlistedClientKeepsSharedASCIIMode() throws {
    let env = try #require(testEnv)
    let ownerID = "com.inkstone.tests.autoascii.shared.owner.\(UUID().uuidString)"
    let otherID = "com.inkstone.tests.autoascii.shared.other.\(UUID().uuidString)"
    let savedGlobal = InputSession.isASCIIModeForAllClients
    defer {
      AutoASCIIModeSessionTracker.shared.discardOriginalShared()
      InputSession.isASCIIModeForAllClients = savedGlobal
      InputSession.isASCIIModeForEachClient[ownerID] = nil
      InputSession.isASCIIModeForEachClient[otherID] = nil
    }
    AutoASCIIModeSessionTracker.shared.discardOriginalShared()
    InputSession.isASCIIModeForAllClients = false
    env.prefs.shareAlphanumericalModeStatusAcrossClients = true
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [ownerID]

    // 清單內客體（如 Ghostty）啟用：自動進入英數模式並記下共用原值 false。
    testSession.clientBundleIdentifier = ownerID
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)

    // 清單外客體（如密碼欄所在 App，或安全輸入還原後重新啟用的客體）啟用：
    // 依共用狀態沿用英數模式，不得把共用旗標還原成中文。
    testSession.clientBundleIdentifier = otherID
    testSession.applyAutoASCIIModeOnActivation()
    #expect(testSession.isASCIIMode)
    #expect(InputSession.isASCIIModeForAllClients)

    // 母開關關閉後才還原原值。
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    testSession.applyAutoASCIIModeOnActivation()
    #expect(!testSession.isASCIIMode)
    #expect(!InputSession.isASCIIModeForAllClients)
  }

  @Test("SS-AutoASCII-011 觸發改寫的客體移出清單後，共用原值於後續 activation 還原")
  func test_AutoASCII_SharedOriginalRestoredAfterOwnerRemoved() throws {
    let env = try #require(testEnv)
    let ownerID = "com.inkstone.tests.autoascii.shared.removed.\(UUID().uuidString)"
    let otherID = "com.inkstone.tests.autoascii.shared.other.\(UUID().uuidString)"
    let savedGlobal = InputSession.isASCIIModeForAllClients
    defer {
      AutoASCIIModeSessionTracker.shared.discardOriginalShared()
      InputSession.isASCIIModeForAllClients = savedGlobal
      InputSession.isASCIIModeForEachClient[ownerID] = nil
      InputSession.isASCIIModeForEachClient[otherID] = nil
    }
    AutoASCIIModeSessionTracker.shared.discardOriginalShared()
    InputSession.isASCIIModeForAllClients = false
    env.prefs.shareAlphanumericalModeStatusAcrossClients = true
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = true
    env.prefs.autoASCIIModeClients = [ownerID]

    testSession.clientBundleIdentifier = ownerID
    testSession.applyAutoASCIIModeOnActivation()
    #expect(InputSession.isASCIIModeForAllClients)

    // 只把該客體移出清單（母開關仍開）→ 共用原值還原。
    env.prefs.autoASCIIModeClients = []
    testSession.clientBundleIdentifier = otherID
    testSession.applyAutoASCIIModeOnActivation()
    #expect(!InputSession.isASCIIModeForAllClients)
    #expect(!testSession.isASCIIMode)
  }

  @Test("SS-AutoASCII-012 停用 Shift 切換時，完整啟用不清除既有的英數模式")
  func test_ASCIIModeSurvivesFullActivationWithShiftToggleDisabled() throws {
    let env = try #require(testEnv)
    let bundleID = "com.inkstone.tests.autoascii.shiftdisabled.\(UUID().uuidString)"
    let savedGlobal = InputSession.isASCIIModeForAllClients
    defer {
      AutoASCIIModeSessionTracker.shared.discardOriginalShared()
      testUI.shiftKeyUpChecker = nil
      InputSession.isASCIIModeForAllClients = savedGlobal
      InputSession.isASCIIModeForEachClient[bundleID] = nil
      env.prefs.togglingAlphanumericalModeWithLShift = true
      env.prefs.togglingAlphanumericalModeWithRShift = true
    }
    AutoASCIIModeSessionTracker.shared.discardOriginalShared()
    testUI.shiftKeyUpChecker = MockShiftKeyUpChecker(useLShift: false, useRShift: false)
    env.prefs.togglingAlphanumericalModeWithLShift = false
    env.prefs.togglingAlphanumericalModeWithRShift = false
    env.prefs.shareAlphanumericalModeStatusAcrossClients = true
    env.prefs.autoSwitchToASCIIModeForSpecifiedClients = false
    InputSession.isASCIIModeForAllClients = true

    // 模擬安全輸入還原所觸發的完整啟用（非快速路徑、且客體不在自動英文清單內）。
    testClientProxy.mockBundleIdentifier = bundleID
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()

    #expect(testSession.isASCIIMode, "停用 Shift 切換時，完整啟用不得把既有的英數模式清回中文。")
    #expect(testSession.clientBundleIdentifier == bundleID)
    #expect(InputSession.isASCIIModeForAllClients)

    // per-client 模式同樣不得被清除。
    env.prefs.shareAlphanumericalModeStatusAcrossClients = false
    InputSession.isASCIIModeForEachClient[bundleID] = true
    InputSession.current = nil
    testSession.isActivated = false
    testSession.performServerActivation()
    #expect(testSession.isASCIIMode)
    #expect(InputSession.isASCIIModeForEachClient[bundleID] == true)
  }
}
