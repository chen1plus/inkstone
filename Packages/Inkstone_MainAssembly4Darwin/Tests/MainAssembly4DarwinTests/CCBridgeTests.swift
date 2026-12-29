import Foundation
import Shared
import Testing

@testable import MainAssembly4Darwin

// MARK: - CCBridgeTests

/// 步天歌繁簡轉換橋接（`ChineseConverter` 於 Darwin 宿主的擴充）單元測試。
///
/// 該橋接的資料源是隨 App bundle 出貨的 `convdict.stringmap`；使用者若啟用「副廠核心辭典」，
/// 路徑會改走容器、內容未必與出貨版本一致——故本測試於執行期間顯式關閉該偏好，
/// 使斷言對象恆為出貨資料。轉換器本身是行程級的惰性單例，故本 Suite 不再另行重設全域狀態。
@Suite(.serialized)
final class CCBridgeTests {
  // MARK: Lifecycle

  init() {
    OSUtils.defaultsStore = InMemoryDefaultsStore()
  }

  // MARK: Internal

  /// P423：DOTF 轉換器依快照明確方向轉換（不讀全域輸入模式），且資料缺失時回 nil 令引擎中止。
  @Test
  func testP423RerankTextConverterUsesExplicitDirectionAndFailsClosedWhenMissing() throws {
    let missing = ChineseConverter.makeRerankTextConverter(using: nil)
    #expect(missing.convert("为家国命运而读书", using: .none) == "为家国命运而读书")
    #expect(missing.convert("为家国命运而读书", using: .simplifiedToTraditional) == nil)
    #expect(missing.convert("為家國命運而讀書", using: .traditionalToSimplified) == nil)

    let prefs = PrefMgr.sharedSansDidSetOps
    let originalUseAftermarketCoreLexicon = prefs.useAftermarketCoreLexicon
    prefs.useAftermarketCoreLexicon = false
    defer { prefs.useAftermarketCoreLexicon = originalUseAftermarketCoreLexicon }

    let converter = ChineseConverter.makeRerankTextConverter()
    #expect(
      converter.convert("为家国命运而读书", using: .simplifiedToTraditional)
        == "為家國命運而讀書"
    )
    #expect(
      converter.convert("為家國命運而讀書", using: .traditionalToSimplified)
        == "为家国命运而读书"
    )
    // `.none` 不轉換，即使文字本身可被轉向。
    #expect(converter.convert("为家国命运而读书", using: .none) == "为家国命运而读书")
  }
}
