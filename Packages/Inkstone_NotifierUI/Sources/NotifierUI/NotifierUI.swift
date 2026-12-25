import Foundation
import UserNotifications

// MARK: - Notifier

/// 飄雲通知：改用 macOS 內建通知中心（UserNotifications）發送。
/// 訊息以第一行作標題、其餘行作內文；橫幅發出後經 `displayLifetime` 自動撤下，
/// 並同時自清通知中心，避免殘留堆疊。提示本身靜音。
public enum Notifier {
  // MARK: Public

  /// 通知橫幅停留秒數（原本自繪卡片約 1.3 秒；系統橫幅動畫較長，給予數秒後取消）。
  public static let displayLifetime: TimeInterval = 3

  /// 相同內容的通知去重窗口（秒），避免熱鍵連按或短時間重複觸發洗版。
  public static let dedupWindow: TimeInterval = 0.3

  public static func notify(message: String) {
    guard let parsed = parse(message: message) else { return }

    let now = Date()
    if let last = lastNotification, last.title == parsed.title, last.body == parsed.body,
       now.timeIntervalSince(last.date) < dedupWindow {
      return
    }
    lastNotification = (title: parsed.title, body: parsed.body, date: now)

    let title = parsed.title
    let body = parsed.body
    let identifier = "Inkstone.notifier.\(UUID().uuidString)"
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { granted, _ in
      guard granted else { return }
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = body
      // 不設 sound，維持原本靜音通知的效果。
      UNUserNotificationCenter.current().add(
        UNNotificationRequest(identifier: identifier, content: content, trigger: nil),
        withCompletionHandler: nil
      )
    }

    // 發出數秒後撤下已送達通知（橫幅隨即收起），並一併移除尚未觸發的 pending request。
    DispatchQueue.main.asyncAfter(deadline: .now() + displayLifetime) {
      let center = UNUserNotificationCenter.current()
      center.removeDeliveredNotifications(withIdentifiers: [identifier])
      center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
  }

  /// 將訊息拆成（標題、內文）：第一行為標題、其餘行合併為內文；去換行後為空字串時回傳 nil。
  static func parse(message: String) -> (title: String, body: String)? {
    guard !message.replacingOccurrences(of: "\n", with: "").isEmpty else { return nil }
    let lines = message.components(separatedBy: "\n")
    return (title: lines[0], body: lines.dropFirst().joined(separator: "\n"))
  }

  // MARK: Private

  private static var lastNotification: (title: String, body: String, date: Date)?
}
