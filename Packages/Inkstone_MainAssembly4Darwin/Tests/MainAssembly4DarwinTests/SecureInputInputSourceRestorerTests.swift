@testable import MainAssembly4Darwin
import Testing

// MARK: - SecureInputInputSourceRestorerTests

/// 安全輸入結束後自動切回墨硯的狀態機：時序決策全部在此釘住，不依賴實際的 TIS／安全輸入。
struct SecureInputInputSourceRestorerTests {
  typealias Snapshot = SecureInputInputSourceRestorer.InputSourceSnapshot

  static let cht = Snapshot(
    identifier: "com.ajarment.inkstone.IMECHT", isInkstone: true, isKeyboardLayout: false
  )
  static let chs = Snapshot(
    identifier: "com.ajarment.inkstone.IMECHS", isInkstone: true, isKeyboardLayout: false
  )
  static let abc = Snapshot(
    identifier: "com.apple.keylayout.ABC", isInkstone: false, isKeyboardLayout: true
  )
  static let japanese = Snapshot(
    identifier: "com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese",
    isInkstone: false,
    isKeyboardLayout: false
  )

  @Test
  func testNoActionWithoutSecureInputEpisode() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    // 使用者自己手動切到 ABC：沒有安全輸入介入，不得搶回。
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 1.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.armedSourceID == nil)
  }

  @Test
  func testRestoresRememberedModeAfterSecureInputWhenSystemSwitchedFirst() {
    var restorer = SecureInputInputSourceRestorer()
    // 選中墨硯（繁體模式）。
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    // 點進密碼欄：系統已先切成 ABC，安全輸入生效。
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.armedSourceID == Self.cht.identifier)
    // 輸入密碼期間不動作。
    #expect(restorer.step(now: 5, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.step(now: 10, isSecureInputEnabled: true, current: Self.abc) == .none)
    // 離開密碼欄：安全輸入解除，仍在緩衝期內。
    #expect(restorer.step(now: 10.5, isSecureInputEnabled: false, current: Self.abc) == .none)
    // 緩衝期過後仍未還原 → 切回墨硯（繁體模式，而非任意一個墨硯模式）。
    let action = restorer.step(now: 10.9, isSecureInputEnabled: false, current: Self.abc)
    #expect(action == .selectInputSource(identifier: Self.cht.identifier))
  }

  @Test
  func testArmsWhenSecureInputFlagTurnsOnBeforeSystemSwitchesSource() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.chs) == .none)
    // 安全輸入剛生效、輸入源尚未被系統切走。
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.chs) == .none)
    #expect(restorer.armedSourceID == Self.chs.identifier)
    #expect(restorer.step(now: 0.75, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.step(now: 1.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(
      restorer.step(now: 1.4, isSecureInputEnabled: false, current: Self.abc)
        == .selectInputSource(identifier: Self.chs.identifier)
    )
  }

  @Test
  func testDoesNotArmWhenInkstoneWasNotRecentlySelected() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    // 使用者早已自行切到 ABC，安全輸入並未強制切走墨硯。
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 10, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.armedSourceID == nil)
    #expect(restorer.step(now: 12, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 13, isSecureInputEnabled: false, current: Self.abc) == .none)
  }

  @Test
  func testDoesNotArmWhenInkstoneWasNeverSelected() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.armedSourceID == nil)
    #expect(restorer.step(now: 1.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 2.0, isSecureInputEnabled: false, current: Self.abc) == .none)
  }

  @Test
  func testDoesNotActWhenSystemRestoresByItself() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.armedSourceID != nil)
    // 安全輸入解除後，系統立刻自己還原為墨硯。
    #expect(restorer.step(now: 2.0, isSecureInputEnabled: false, current: Self.cht) == .none)
    #expect(restorer.armedSourceID == nil)
    // 之後使用者自行切到 ABC：不再介入。
    #expect(restorer.step(now: 2.5, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 3.0, isSecureInputEnabled: false, current: Self.abc) == .none)
  }

  @Test
  func testRetriesAtRetryIntervalThenGivesUpAfterTimeout() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    // 安全輸入於 2.0 解除；緩衝期 0.3 秒。
    #expect(restorer.step(now: 2.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 2.2, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(
      restorer.step(now: 2.35, isSecureInputEnabled: false, current: Self.abc)
        == .selectInputSource(identifier: Self.cht.identifier)
    )
    // 未達重試間隔（0.25 秒）不重複嘗試。
    #expect(restorer.step(now: 2.5, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(
      restorer.step(now: 2.65, isSecureInputEnabled: false, current: Self.abc)
        == .selectInputSource(identifier: Self.cht.identifier)
    )
    // 超過容忍時限（解除後 5 秒）即放棄，不再打擾。
    #expect(restorer.step(now: 7.2, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.armedSourceID == nil)
    #expect(restorer.step(now: 8.0, isSecureInputEnabled: false, current: Self.abc) == .none)
  }

  @Test
  func testDoesNotStealFromAnotherInputMethodAfterSecureInputEnds() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.step(now: 2.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    // 使用者自行切到另一個輸入法：不是系統鍵盤佈局，不搶奪。
    #expect(restorer.step(now: 2.5, isSecureInputEnabled: false, current: Self.japanese) == .none)
    #expect(restorer.step(now: 3.0, isSecureInputEnabled: false, current: Self.japanese) == .none)
    // 超過容忍時限後解除武裝。
    #expect(restorer.step(now: 7.5, isSecureInputEnabled: false, current: Self.japanese) == .none)
    #expect(restorer.armedSourceID == nil)
  }

  @Test
  func testKeepsArmedAcrossRapidSecureInputReentry() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    // 短暫解除（仍在緩衝期內）後立刻又進入安全輸入。
    #expect(restorer.step(now: 1.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 1.1, isSecureInputEnabled: true, current: Self.abc) == .none)
    // 此時距上次選中墨硯已超過武裝記憶窗，但上一輪已武裝，不得被清掉。
    #expect(restorer.armedSourceID == Self.cht.identifier)
    #expect(restorer.step(now: 5.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 5.2, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(
      restorer.step(now: 5.4, isSecureInputEnabled: false, current: Self.abc)
        == .selectInputSource(identifier: Self.cht.identifier)
    )
  }

  @Test
  func testResetClearsArmedState() {
    var restorer = SecureInputInputSourceRestorer()
    #expect(restorer.step(now: 0, isSecureInputEnabled: false, current: Self.cht) == .none)
    #expect(restorer.step(now: 0.5, isSecureInputEnabled: true, current: Self.abc) == .none)
    #expect(restorer.armedSourceID != nil)
    // 偏好被關閉。
    restorer.reset()
    #expect(restorer.armedSourceID == nil)
    #expect(restorer.step(now: 2.0, isSecureInputEnabled: false, current: Self.abc) == .none)
    #expect(restorer.step(now: 3.0, isSecureInputEnabled: false, current: Self.abc) == .none)
  }
}
