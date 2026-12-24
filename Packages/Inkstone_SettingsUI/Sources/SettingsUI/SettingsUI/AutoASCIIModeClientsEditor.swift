// 本檔為 SwiftUI 專屬；「切換到指定 App 自動進入英文模式」之 App 清單編輯器。

import SwiftUI
import UniformTypeIdentifiers

@available(macOS 14, *)
internal struct AutoASCIIModeClientsEditor: View {
  internal var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 6) {
        Button("i18n:Common.Add".i18n) {
          isShowingAddSheet = true
        }
        .help("i18n:ClientManager.EnterBundleIdentifier".i18n)
        Button("i18n:Common.JustSelect".i18n + "…") {
          isShowingAppPicker = true
        }
        .fileImporter(
          isPresented: $isShowingAppPicker,
          allowedContentTypes: [.applicationBundle],
          allowsMultipleSelection: true
        ) { result in
          guard case let .success(urls) = result else { return }
          let identifiers = urls.compactMap { Bundle(url: $0)?.bundleIdentifier }
          addClients(identifiers)
        }
        Spacer()
        Button("i18n:Common.RemoveSelected".i18n) {
          removeSelectedClients()
        }
        .disabled(selectedIDs.isEmpty)
      }
      .controlSize(.small)
      Table(clients, selection: $selectedIDs) {
        TableColumn("") { client in
          Text(client.bundleID)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      .tableColumnHeaders(.hidden)
      .tableStyle(.bordered)
      .frame(height: 140)
      .onDrop(of: [.fileURL], isTargeted: nil) { providers in
        handleClientDrop(providers: providers)
      }
      Text("i18n:UserDef.kAutoASCIIModeClients.description".i18n)
        .settingsDescription()
    }
    .onAppear { reloadList() }
    .sheet(isPresented: $isShowingAddSheet) {
      AddAutoASCIIModeClientSheetView { rawLines in
        addClients(rawLines)
      }
    }
    .alert(
      "i18n:ErrorMessage.InvalidAppBundle".i18n,
      isPresented: $isShowingInvalidBundleAlert
    ) {
      Button("i18n:Common.OK".i18n, role: .cancel) {}
    } message: {
      Text("i18n:Common.PleaseTryAgain".i18n)
    }
  }

  // MARK: Private

  private struct IdentifiableClient: Identifiable {
    let bundleID: String
    var id: String { bundleID }
  }

  @State private var clients: [IdentifiableClient] = []
  @State private var selectedIDs: Set<String> = []
  @State private var isShowingAddSheet = false
  @State private var isShowingAppPicker = false
  @State private var isShowingInvalidBundleAlert = false

  private func addClients(_ rawIDs: [String]) {
    PrefMgr.shared.autoASCIIModeClients = AutoASCIIModeClientList.adding(
      rawIDs, to: PrefMgr.shared.autoASCIIModeClients
    )
    reloadList()
  }

  private func removeSelectedClients() {
    PrefMgr.shared.autoASCIIModeClients = AutoASCIIModeClientList.removing(
      selectedIDs, from: PrefMgr.shared.autoASCIIModeClients
    )
    selectedIDs.removeAll()
    reloadList()
  }

  private func reloadList() {
    clients = AutoASCIIModeClientList.normalize(PrefMgr.shared.autoASCIIModeClients)
      .map { IdentifiableClient(bundleID: $0) }
  }

  nonisolated private static func parseFileURL(from item: Any?) -> URL? {
    if let data = item as? Data {
      return URL(dataRepresentation: data, relativeTo: nil)
    }
    if let url = item as? URL {
      return url
    }
    if let url = item as? NSURL {
      return url as URL
    }
    return nil
  }

  private func handleClientDrop(providers: [NSItemProvider]) -> Bool {
    let acceptableProviders = providers.filter {
      $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
    }
    guard !acceptableProviders.isEmpty else { return false }
    acceptableProviders.forEach { provider in
      provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
        guard let url = Self.parseFileURL(from: item), url.pathExtension == "app" else { return }
        DispatchQueue.main.async {
          if let identifier = Bundle(url: url)?.bundleIdentifier {
            addClients([identifier])
          } else {
            isShowingInvalidBundleAlert = true
          }
        }
      }
    }
    return true
  }
}

@available(macOS 14, *)
private struct AddAutoASCIIModeClientSheetView: View {
  @Environment(\.dismiss)
  private var dismiss
  @State private var inputText: String = {
    let existing = Set(PrefMgr.shared.autoASCIIModeClients)
    let recentClients = SettingsUIHost.shared.recentClientBundleIdentifiers().keys
      .filter { !existing.contains($0) }
    return recentClients.sorted().joined(separator: "\n")
  }()

  var onCommit: ([String]) -> Void

  var body: some View {
    VStack(spacing: 12) {
      Text("i18n:ClientManager.EnterBundleIdentifier".i18n)
        .font(.headline)
      Text("i18n:PhraseEditor.OneRecordPerLine".i18n)
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
      TextEditor(text: $inputText)
        .font(.system(.body, design: .monospaced))
        .frame(minWidth: 350, minHeight: 180)
        .border(Color.secondary.opacity(0.3))
      HStack {
        Spacer()
        Button("i18n:Common.Cancel".i18n, role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
        Button("i18n:Common.OK".i18n) {
          onCommit(inputText.components(separatedBy: "\n"))
          dismiss()
        }
        .keyboardShortcut(.defaultAction)
        .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
    }
    .padding()
    .frame(minWidth: 420)
  }
}
