import AppKit
import Carbon

// MARK: - SecureInputInputSourceRestorer

/// 安全輸入（SecureEventInput）結束後自動切回墨硯的狀態機。
///
/// 只負責決策、不觸碰任何系統 API：時間、安全輸入狀態、目前輸入源皆由呼叫端餵入，
/// 回傳的 `Action` 再由宿主執行。如此一來整段時序邏輯可以脫離 TIS 以單元測試固定。
///
/// 背景：macOS 在密碼欄位取得焦點時會啟用安全輸入，並把輸入源強制切換為系統的 ASCII
/// 鍵盤佈局；離開密碼欄位、安全輸入解除後，系統通常會把輸入源還原為原本的輸入法，但有時
/// 會失敗而停留在該鍵盤佈局。當使用者開啟對應偏好時，本狀態機在「安全輸入開始前選中的是
/// 墨硯」的前提下，於安全輸入結束後補做這個還原。
struct SecureInputInputSourceRestorer {
  // MARK: Internal

  struct InputSourceSnapshot: Equatable {
    /// 目前選中的輸入源識別碼（`kTISPropertyInputSourceID`）。
    var identifier: String
    /// 是否為墨硯自身的輸入模式。
    var isInkstone: Bool
    /// 是否為系統鍵盤佈局（`kTISTypeKeyboardLayout`）。
    var isKeyboardLayout: Bool
  }

  enum Action: Equatable {
    case none
    case selectInputSource(identifier: String)
  }

  /// 安全輸入解除後，先讓系統自行還原的緩衝時間。
  var gracePeriod: TimeInterval = 0.3
  /// 武裝條件之一：「安全輸入生效前最近一次選中的墨硯」距今不得超過此秒數。
  var armingMemoryWindow: TimeInterval = 3.0
  /// 安全輸入解除後，持續嘗試還原的最長時間。
  var restoreTimeout: TimeInterval = 5.0
  /// 兩次還原嘗試之間的最小間隔。
  var retryInterval: TimeInterval = 0.25

  private(set) var armedSourceID: String?

  /// 清空所有狀態（例如偏好被關閉時）。
  mutating func reset() {
    armedSourceID = nil
    lastInkstoneSourceID = nil
    lastInkstoneAt = nil
    wasSecureInputEnabled = false
    secureInputEndedAt = nil
    lastRestoreAttemptAt = nil
  }

  /// 推進一拍，回傳這一拍應執行的動作。
  mutating func step(
    now: TimeInterval,
    isSecureInputEnabled: Bool,
    current: InputSourceSnapshot
  )
    -> Action {
    if current.isInkstone {
      lastInkstoneSourceID = current.identifier
      lastInkstoneAt = now
    }

    let didEnterSecureInput = isSecureInputEnabled && !wasSecureInputEnabled
    let didLeaveSecureInput = !isSecureInputEnabled && wasSecureInputEnabled
    wasSecureInputEnabled = isSecureInputEnabled

    if didEnterSecureInput, armedSourceID == nil {
      if current.isInkstone {
        // 安全輸入剛生效、系統尚未切走輸入源：當下選中的墨硯模式就是還原目標。
        armedSourceID = current.identifier
      } else if current.isKeyboardLayout,
                let lastInkstoneSourceID,
                let lastInkstoneAt,
                now - lastInkstoneAt <= armingMemoryWindow {
        // 系統已先把輸入源切成 ASCII 鍵盤佈局，而上一拍（或不久前）選中的仍是墨硯。
        armedSourceID = lastInkstoneSourceID
      }
      secureInputEndedAt = nil
      lastRestoreAttemptAt = nil
    }

    if didLeaveSecureInput {
      secureInputEndedAt = now
      lastRestoreAttemptAt = nil
    }

    // 安全輸入仍生效時不動作：此時系統會擋下切換，也不該打斷密碼輸入。
    guard !isSecureInputEnabled, let targetSourceID = armedSourceID else { return .none }

    if current.isInkstone {
      // 系統（或使用者）已切回墨硯，解除武裝。
      disarm()
      return .none
    }

    guard let secureInputEndedAt else { return .none }
    let elapsed = now - secureInputEndedAt
    guard elapsed <= restoreTimeout else {
      disarm()
      return .none
    }
    guard elapsed >= gracePeriod else { return .none }

    // 只補救「停留在系統鍵盤佈局」的情況；若此刻選中的是其他輸入法，不搶奪。
    guard current.isKeyboardLayout else { return .none }
    if let lastRestoreAttemptAt, now - lastRestoreAttemptAt < retryInterval {
      return .none
    }
    lastRestoreAttemptAt = now
    return .selectInputSource(identifier: targetSourceID)
  }

  // MARK: Private

  private var lastInkstoneSourceID: String?
  private var lastInkstoneAt: TimeInterval?
  private var wasSecureInputEnabled = false
  private var secureInputEndedAt: TimeInterval?
  private var lastRestoreAttemptAt: TimeInterval?

  private mutating func disarm() {
    armedSourceID = nil
    secureInputEndedAt = nil
    lastRestoreAttemptAt = nil
  }
}

// MARK: - SecureInputRestorationWatcher

/// 常駐於輸入法行程內的安全輸入還原監看器。
///
/// 每 `scanInterval` 秒讀一次安全輸入狀態與目前輸入源，交給
/// ``SecureInputInputSourceRestorer`` 決策；偏好關閉時僅清空狀態、不做任何事。
public final class SecureInputRestorationWatcher {
  // MARK: Lifecycle

  private init() {}

  deinit {
    removeTimer()
  }

  // MARK: Public

  public static let shared = SecureInputRestorationWatcher()

  /// 輪詢週期。
  public static let scanInterval: TimeInterval = 0.5

  public func deployTimer() {
    guard timer == nil else { return }
    let newTimer = Timer.scheduledTimer(
      timeInterval: Self.scanInterval, target: self, selector: #selector(checkAndHandle(_:)),
      userInfo: nil, repeats: true
    )
    newTimer.tolerance = Self.scanInterval / 5
    timer = newTimer
    vCLog(
      "SecureInputRestorationWatcher is online, polling every \(Self.scanInterval) seconds."
    )
  }

  nonisolated public func removeTimer() {
    mainSync {
      timer?.invalidate()
      timer = nil
    }
  }

  @objc
  public func checkAndHandle(_: Timer) {
    guard !OSUtils.isRunningUnitTests else { return }
    guard PrefMgr.shared.restoreInkstoneAfterSecureInput else {
      restorer.reset()
      return
    }
    let action = restorer.step(
      now: Date().timeIntervalSinceReferenceDate,
      isSecureInputEnabled: IsSecureEventInputEnabled(),
      current: currentSnapshot()
    )
    switch action {
    case .none:
      break
    case let .selectInputSource(identifier):
      restore(identifier)
    }
  }

  // MARK: Internal

  var restorer = SecureInputInputSourceRestorer()

  // MARK: Private

  private var timer: Timer?
  private var inkstoneInputSources: [String: TISInputSource]?

  /// 墨硯自身的輸入模式（以 `kTISPropertyInputSourceID` 為鍵）。
  ///
  /// 只快取一次：輸入模式清單在行程存活期間不會變動；若當下查無實例（例如 bundle 尚未被
  /// LaunchServices 納管），則不快取、下一拍重試。
  private func inkstoneSourcesByID() -> [String: TISInputSource] {
    if let inkstoneInputSources { return inkstoneInputSources }
    var result: [String: TISInputSource] = [:]
    for source in TISInputSource.allRegisteredInstancesOfThisInputMethod
      where !source.identifier.isEmpty {
      result[source.identifier] = source
    }
    guard !result.isEmpty else { return result }
    inkstoneInputSources = result
    return result
  }

  private func currentSnapshot() -> SecureInputInputSourceRestorer.InputSourceSnapshot {
    let current = TISInputSource.currentKeyboardInputSource
    let identifier = current.identifier
    return .init(
      identifier: identifier,
      isInkstone: inkstoneSourcesByID()[identifier] != nil,
      isKeyboardLayout: current.inputSourceType == (kTISTypeKeyboardLayout as String)
    )
  }

  private func restore(_ identifier: String) {
    guard let target = inkstoneSourcesByID()[identifier] else {
      vCLog("SecureInputRestorationWatcher: cannot find input source \(identifier) to restore.")
      return
    }
    let succeeded = target.select()
    vCLog(
      "SecureInputRestorationWatcher: restoring \(identifier) after secure input ended, succeeded=\(succeeded)."
    )
  }
}
