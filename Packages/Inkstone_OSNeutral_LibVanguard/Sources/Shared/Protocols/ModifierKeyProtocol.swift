// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

// MARK: - ModifierKeyHitCheckerProtocol

/// 修飾鍵單次敲擊偵測器的共用介面。
public protocol ModifierKeyHitCheckerProtocol: AnyObject {
  func check(_ event: some InputSignalProtocol) -> Bool
}

// MARK: - ShiftKeyUpCheckerProtocol

/// Shift 單獨敲擊偵測器介面。
public protocol ShiftKeyUpCheckerProtocol: ModifierKeyHitCheckerProtocol {
  var toggleWithLShift: Bool { get set }
  var toggleWithRShift: Bool { get set }
}

extension ShiftKeyUpCheckerProtocol {
  public var enabled: Bool { toggleWithLShift || toggleWithRShift }
}

// MARK: - CapsLockTogglerProtocol

/// Caps Lock 狀態查詢與切換介面。
public protocol CapsLockTogglerProtocol {
  var isOn: Bool { get set }
}
