import Foundation
import SwiftExtension

// MARK: - IMKHelper

public enum IMKHelper {
  public struct CarbonKeyboardLayout {
    var strName: String = ""
    var strValue: String = ""
  }

  /// 墨硯有專門統計過，實際上會有差異的英數鍵盤佈局只有這幾種。
  /// 精簡成這種清單的話，不但節省 SwiftUI 的繪製壓力，也方便使用者做選擇。
  public static let arrWhitelistedKeyLayoutsASCII: [String] = {
    var results = LatinKeyboardMappings.allCases
    results = results.filter {
      ![.qwertyUS, .qwertzGerman, .azertyFrench].contains($0)
    }
    return results.map(\.rawValue)
  }()

  /// 輸入法本體之 bundle 識別碼。
  ///
  /// - Note: 不以 `Bundle.main` 代勞：`IMKHelper` 亦被安裝器行程連結，而那裡的主 bundle 是
  ///   安裝器、不是輸入法。此值與 entitlement／連線名所用者一致。
  /// - Important: 必須保留中間的 `.inputmethod.` 元件；macOS 26/27 的 TIS 掃描器會
  ///   默默略過不含此元件的輸入法 bundle。模式識別碼仍沿用舊前綴，見 `Shared.InputMode`。
  public static let inputMethodBundleIdentifier = "com.ajarment.inputmethod.inkstone"
}

#if canImport(IMKSwift)

  import IMKSwift

  extension IMKHelper {
    public static var allowedAlphanumericalTISInputSources: [TISInputSource.KeyboardLayout] {
      let allTISKeyboardLayouts = TISInputSource.getAllTISInputKeyboardLayoutMap()
      return arrWhitelistedKeyLayoutsASCII.compactMap { allTISKeyboardLayouts[$0] }
    }
  }

  // MARK: - 與輸入法的具體的安裝過程有關的命令

  extension IMKHelper {
    @discardableResult
    public static func registerInputMethod() -> Int32 {
      TISInputSource.registerInputMethod() ? 0 : -1
    }
  }

#endif
