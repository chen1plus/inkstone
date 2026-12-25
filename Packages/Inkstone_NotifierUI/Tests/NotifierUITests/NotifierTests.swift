import Testing

@testable import NotifierUI

/// 鎖定 `Notifier` 訊息解析規則的單元測試（Swift Testing Macro）。
struct NotifierTests {
  @Test
  func singleLineBecomesTitleOnly() {
    let parsed = Notifier.parse(message: "單行提示")
    #expect(parsed?.title == "單行提示")
    #expect(parsed?.body == "")
  }

  @Test
  func twoLinesSplitIntoTitleAndBody() {
    let parsed = Notifier.parse(message: "標題\n開")
    #expect(parsed?.title == "標題")
    #expect(parsed?.body == "開")
  }

  @Test
  func multipleBodyLinesAreJoined() {
    let parsed = Notifier.parse(message: "標題\n第一行\n第二行")
    #expect(parsed?.title == "標題")
    #expect(parsed?.body == "第一行\n第二行")
  }

  @Test
  func emptyOrNewlineOnlyMessageReturnsNil() {
    #expect(Notifier.parse(message: "") == nil)
    #expect(Notifier.parse(message: "\n") == nil)
    #expect(Notifier.parse(message: "\n\n") == nil)
  }
}
