import AppKit

// MARK: - SessionUI

public final class SessionUI: SessionUIProtocol {
  // MARK: Lifecycle

  private init() {
    self.candidateUI = CtlCandidateTDK()
  }

  // MARK: Public

  public static let shared = SessionUI()

  public var currentSessionID: UUID = .init()

  /// Shift 按鍵事件分析器的副本。
  public let shiftKeyUpChecker: (any ShiftKeyUpCheckerProtocol)? = ShiftKeyUpChecker(
    useLShift: PrefMgr.shared.togglingAlphanumericalModeWithLShift,
    useRShift: PrefMgr.shared.togglingAlphanumericalModeWithRShift
  )

  /// CapsLock 按键事件分析器的副本。
  public let capsLockHitChecker: (any ModifierKeyHitCheckerProtocol)? = CpLkHitChecker()

  /// 用來控制 CapsLock 狀態的模組的副本。
  public let capsLockToggler: (any CapsLockTogglerProtocol)? = CapsLockToggler.shared

  /// 浮動組字窗的副本。
  public let pcb: (any PCBProtocol)? = PopupCompositionBuffer()

  /// 工具提示視窗的副本。
  public let tooltipUI: (any TooltipUIProtocol)? = TooltipUI()

  /// 打字模式提示專用的輔助工具提示視窗副本。
  public let statusUI: (any TooltipUIProtocol)? = StatusUI()

  /// 目前在用的的選字窗副本。Layout 預設值不再重要，因為使用時會就地重新賦值。
  public let candidateUI: (any CtlCandidateProtocol)?
}

extension SessionUI {
  public func resyncShiftKeyUpCheckerSettings() {
    shiftKeyUpChecker?.toggleWithLShift = PrefMgr.shared
      .togglingAlphanumericalModeWithLShift
    shiftKeyUpChecker?.toggleWithRShift = PrefMgr.shared
      .togglingAlphanumericalModeWithRShift
  }
}
