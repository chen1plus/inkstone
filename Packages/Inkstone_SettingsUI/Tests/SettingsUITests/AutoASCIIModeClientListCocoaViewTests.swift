import AppKit
import Foundation
import Shared
import Testing

@testable import SettingsUI

@Suite(.serialized)
private struct AutoASCIIModeClientListCocoaViewTests {
  @Test("清單偏好已登記於行為分頁的搜尋映射（含自訂繪製項）")
  func searchTabMappingIncludesListPreference() {
    #expect(SettingsUserDefTabs.swiftUI[.kAutoASCIIModeClients] == [.tabBehavior])
    #expect(SettingsUserDefTabs.appKit[.kAutoASCIIModeClients] == [.tabBehavior])
  }

  @Test("AppKit 清單：選取列後移除按鈕啟用，點擊移除後寫入偏好並復原停用")
  func selectionEnablesRemoveButtonAndRemovalWorks() {
    let original = PrefMgr.shared.autoASCIIModeClients
    defer { PrefMgr.shared.autoASCIIModeClients = original }

    let bundleA = "com.inkstone.tests.cocoa.remove.a"
    let bundleB = "com.inkstone.tests.cocoa.remove.b"
    PrefMgr.shared.autoASCIIModeClients = [bundleA, bundleB]

    let view = AutoASCIIModeClientListCocoaView(width: 500)
    #expect(view.tblClients.numberOfRows == 2)
    #expect(!view.btnRemove.isEnabled)

    view.tblClients.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
    view.tableViewSelectionDidChange(
      Notification(name: NSTableView.selectionDidChangeNotification)
    )
    #expect(view.btnRemove.isEnabled)

    view.btnRemove.performClick(nil)
    let remaining = PrefMgr.shared.autoASCIIModeClients
    #expect(remaining == [bundleB])
    #expect(view.tblClients.numberOfRows == 1)
    #expect(!view.btnRemove.isEnabled)
  }
}
