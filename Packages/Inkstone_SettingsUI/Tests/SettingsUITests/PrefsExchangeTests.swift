import Foundation
import Shared
import Testing

@testable import SettingsUI

// MARK: - PrefsExchangeTests

/// `PrefsExchange`（JSON 偏好匯入）之測試。
///
/// 隔離作法比照 `CtlSettingsUITests`：以記憶體容器 `InMemoryDefaultsStore` 覆蓋
/// `OSUtils.defaultsStore`、並將 `OSUtils.isRunningUnitTests` 設為真；`deinit` 復原。
///
/// @Suite(.serialized)
final class PrefsExchangeTests {
  // MARK: Lifecycle

  init() {
    OSUtils.defaultsStore = InMemoryDefaultsStore()
    OSUtils.isRunningUnitTests = true
    UserDef.resetAll()
  }

  deinit {
    // `deinit` 為 nonisolated，而 `UserDef.resetAll()` 繫於 MainActor，故僅在此復原旗標；
    // 各測試之 `init` 皆已自行 `UserDef.resetAll()`。
    OSUtils.isRunningUnitTests = false
  }

  // MARK: Internal

  // MARK: - 檔案／拖放匯入

  /// 開發者分頁之檔案／拖放路徑所走之收尾：解碼 → 摘除保留鍵 → 逐鍵驗證 → 和解。
  @Test
  func testApplyPrefsJSONFromDataStripsReservedKeys() throws {
    let target = UserDef.kIsDebugModeEnabled
    let json = """
    {"__UserDefMeta": {"title": "X"}, "\(target.rawValue)": true, "NoSuchKey": 1}
    """
    let result = PrefsExchange.applyPrefsJSONFromData(Data(json.utf8))
    #expect(result.successes == [target.rawValue])
    #expect(result.failures.map(\.key) == ["NoSuchKey"])
    #expect(OSUtils.defaultsStore.object(forKey: target.rawValue) as? Bool == true)
    // 解不出 JSON 時，不得崩潰、亦不得誤判為成功。
    let broken = PrefsExchange.applyPrefsJSONFromData(Data("hello".utf8))
    #expect(broken.successes.isEmpty)
    #expect(broken.failures.map(\.key) == ["(root)"])
  }
}
