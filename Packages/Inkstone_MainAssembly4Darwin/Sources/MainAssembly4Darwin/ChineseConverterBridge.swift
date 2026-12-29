import Foundation
import LexiconAssembly
import Shared

extension ChineseConverter {
  // MARK: Public

  private static let hotenkaSingleton: HotenkaChineseConverter? = {
    guard let path = LXMgr.getBundleDataPath("convdict", ext: "stringmap") else { return nil }
    return try? HotenkaChineseConverter(stringMapPath: path)
  }()

  /// 供 DOTF 重排（P423）於背景使用之唯讀轉換器：方向由快照明確傳入，不讀全域輸入模式。
  ///
  /// 於主執行緒建立並預先取得轉換器實例，回傳的閉包只持有 Sendable 的轉換器，
  /// 故背景呼叫不會碰觸任何主執行緒狀態；資料不可用時回傳 `nil`，由引擎中止該次重排。
  public static func makeRerankTextConverter() -> LXAssembly.RerankTextConverter {
    makeRerankTextConverter(using: hotenkaSingleton)
  }

  static func makeRerankTextConverter(
    using converter: HotenkaChineseConverter?
  )
    -> LXAssembly.RerankTextConverter {
    LXAssembly.RerankTextConverter { text, conversion in
      switch conversion {
      case .none:
        return text
      case .simplifiedToTraditional:
        guard let converter else { return nil }
        return converter.convert(text, to: .zhHantTW)
      case .traditionalToSimplified:
        guard let converter else { return nil }
        return converter.convert(text, to: .zhHansCN)
      }
    }
  }

  /// CrossConvert.
  ///
  /// - Parameter string: Text in Original Script.
  /// - Returns: Text converted to Different Script.
  public static func crossConvert(_ string: String) -> String {
    switch IMEApp.currentInputMode {
    case .imeModeCHS:
      return hotenkaSingleton?.convert(string, to: .zhHantTW) ?? string
    case .imeModeCHT:
      return hotenkaSingleton?.convert(string, to: .zhHansCN) ?? string
    default:
      return string
    }
  }
}
