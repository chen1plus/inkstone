import Foundation

// MARK: - IMKHelper Extension

extension IMKHelper {
  public static var currentBasicKeyboardLayout: String {
    OSUtils.defaultsStore.string(forKey: "BasicKeyboardLayout") ?? ""
  }

  public static var isDynamicBasicKeyboardLayoutEnabled: Bool {
    Self.arrDynamicBasicKeyLayouts
      .contains(currentBasicKeyboardLayout) || !currentBasicKeyboardLayout.isEmpty
  }
}
