import Foundation

// MARK: - RerankSettingsSupport

/// Shared helpers for the external reranker settings UI.
enum RerankSettingsSupport {
  /// Returns a localized validation message for the manifest at the given path.
  static func manifestValidationMessage(for path: String) -> String {
    let trimmedPath = path.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmedPath.isEmpty else {
      return "i18n:settings.externalReranker.status.unset".i18n
    }
    let url = URL(fileURLWithPath: trimmedPath)
    do {
      let manifest = try LXAssembly.RerankManifest.load(from: url)
      try manifest.validate(rootURL: url.deletingLastPathComponent())
      return String(
        format: "i18n:settings.externalReranker.status.valid:%@:%d".i18n,
        manifest.identifier,
        manifest.maxCandidates
      )
    } catch {
      return String(
        format: "i18n:settings.externalReranker.status.invalid:%@".i18n,
        String(describing: error)
      )
    }
  }

  /// Extracts bundle identifiers from selected app URLs and merges them into the existing list.
  static func addingDisabledClients(from urls: [URL], to existing: [String]) -> [String] {
    var result = Set(existing)
    for url in urls {
      guard let bundleIdentifier = Bundle(url: url)?.bundleIdentifier,
            !bundleIdentifier.isEmpty
      else { continue }
      result.insert(bundleIdentifier)
    }
    return result.sorted()
  }

  /// Clears the external reranker preferences without touching any user-supplied files.
  static func resetExternalRerankerPreferences() {
    PrefMgr.shared.useExternalReranker = false
    PrefMgr.shared.externalRerankerManifestPath = ""
    PrefMgr.shared.externalRerankerDisabledClients = []
  }
}
