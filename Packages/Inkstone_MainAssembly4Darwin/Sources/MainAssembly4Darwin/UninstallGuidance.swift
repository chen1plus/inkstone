import AppKit

// MARK: - Manual uninstall guidance

enum UninstallGuidance {
  // MARK: Internal

  /// Shows an NSAlert explaining that the sandboxed IME cannot trash its own bundle.
  static func showFailureAlert() {
    let alert = NSAlert()
    alert.messageText = "i18n:Uninstaller.Title".i18n
    alert.informativeText = "i18n:Uninstaller.failureGuidance".i18n
    alert.addButton(withTitle: "i18n:Uninstaller.openWikiPage".i18n)
    alert.addButton(withTitle: "i18n:Common.NotNow".i18n)
    let result = alert.runModal()
    NSApp.popup()
    if result == .alertFirstButtonReturn {
      if let url = URL(string: wikiURL) {
        NSWorkspace.shared.open(url)
      }
    }
  }

  /// Prints CLI guidance when the sandboxed IME cannot trash its own bundle.
  static func printCLIGuidance() {
    var lines = """
    Inkstone cannot move its own bundle to the Trash from a sandboxed input method process.
    Please follow the manual uninstall guide:
    \(wikiURL)
    """
    if let scriptURL = Bundle.main.url(forResource: "uninstall", withExtension: "sh"),
       FileManager.default.fileExists(atPath: scriptURL.path) {
      lines +=
        "\n\nIf you are running the installed bundle, you may also review and run:\n  \(scriptURL.path)\nThe script lists the files and folders that need to be removed."
    }
    print(lines)
  }

  // MARK: Private

  private static let wikiURL = "https://github.com/vChewing/vChewing-macOS/wiki/HOW_TO_UNINSTALL"
}
