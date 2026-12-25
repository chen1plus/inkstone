import Foundation

// MARK: - PrefsExchange

/// 開發者分頁之 JSON 偏好匯入——與介面無關之部分：解碼 → 摘除中介辭典 → 逐鍵驗證
/// → 和解（`PrefMgr.reconcileAfterExternalPrefsImport()`）。檔案匯入與其拖放共用此處。
public enum PrefsExchange {
  // MARK: Public

  /// 檔案／拖放路徑：解碼 → 摘除中介辭典 → 逐鍵驗證 → 和解。
  /// - Parameter data: 偏好交換格式之 JSON 內容。
  /// - Returns: 逐鍵之匯入結果。
  @discardableResult
  public static func applyPrefsJSONFromData(_ data: Data) -> UserDef.ImportResult {
    let (_, result) = UserDef.importFromExchangeJSON(data)
    return reconciled(result)
  }

  // MARK: Private

  /// 僅在確有成功寫入時才啟動和解——無寫入即無推式副作用可補。
  private static func reconciled(_ result: UserDef.ImportResult) -> UserDef.ImportResult {
    if !result.successes.isEmpty { PrefMgr.shared.reconcileAfterExternalPrefsImport() }
    return result
  }
}
