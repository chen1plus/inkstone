import AppKit
import UniformTypeIdentifiers

/// 「切換到指定 App 自動進入英文模式」之 App 清單編輯器（AppKit 版）。
///
/// 母開關（`kAutoSwitchToASCIIModeForSpecifiedClients`）由所在面板以 `renderCocoa` 繪製，
/// 本視圖只負責管理 `PrefMgr.shared.autoASCIIModeClients` 這份 bundle identifier 清單。
public final class AutoASCIIModeClientListCocoaView: NSStackView, NSTableViewDataSource, NSTableViewDelegate {
  // MARK: Lifecycle

  public init(width: CGFloat) {
    let innerWidth = width - 16
    let tableView = Self.makeTableView(columnWidth: innerWidth)
    let scrollView = Self.makeScrollView(for: tableView, width: innerWidth)
    let btnAdd = Self.makeSmallButton("i18n:Common.Add")
    let btnSelect = Self.makeSmallButton("i18n:Common.JustSelect")
    let btnRemove = Self.makeSmallButton("i18n:Common.RemoveSelected")

    let buttonsRow = NSStackView(views: [btnAdd, btnSelect, NSView(), btnRemove])
    buttonsRow.orientation = .horizontal
    buttonsRow.spacing = 6

    self.tblClients = tableView
    self.clientsList = AutoASCIIModeClientList.normalize(PrefMgr.shared.autoASCIIModeClients)
    self.btnRemove = btnRemove

    super.init(frame: .zero)
    orientation = .vertical
    alignment = .leading
    spacing = 8

    configureButtons(
      btnAdd: btnAdd,
      btnSelect: btnSelect,
      btnRemove: btnRemove,
      tableView: tableView
    )
    addArrangedSubview(buttonsRow)
    addArrangedSubview(scrollView)
    let descLabel = "i18n:UserDef.kAutoASCIIModeClients.description"
      .makeNSLabel(descriptive: true, fixWidth: innerWidth)
    addArrangedSubview(descLabel)

    _ = buttonsRow.makeSimpleConstraint(.width, relation: .equal, value: innerWidth)
    _ = scrollView.makeSimpleConstraint(.width, relation: .equal, value: innerWidth)
    _ = scrollView.makeSimpleConstraint(.height, relation: .equal, value: 140)
    _ = descLabel.makeSimpleConstraint(.width, relation: .lessThanOrEqual, value: innerWidth)
  }

  @available(*, unavailable)
  public required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: Public

  override public func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    tblClients.reloadData()
    updateRemoveButton()
  }

  // MARK: - NSTableViewDataSource / NSTableViewDelegate

  public func numberOfRows(in _: NSTableView) -> Int {
    clientsList.count
  }

  public func tableViewSelectionDidChange(_: Notification) {
    updateRemoveButton()
  }

  public func tableView(
    _: NSTableView,
    objectValueFor _: NSTableColumn?,
    row: Int
  )
    -> Any? {
    guard clientsList.indices.contains(row) else { return "" }
    return clientsList[row]
  }

  public func tableView(
    _: NSTableView,
    validateDrop info: NSDraggingInfo,
    proposedRow _: Int,
    proposedDropOperation _: NSTableView.DropOperation
  )
    -> NSDragOperation {
    validateAppBundlesDrop(neta: info) == nil ? [] : .copy
  }

  public func tableView(
    _: NSTableView,
    acceptDrop info: NSDraggingInfo,
    row _: Int,
    dropOperation _: NSTableView.DropOperation
  )
    -> Bool {
    guard let urls = validateAppBundlesDrop(neta: info) else { return false }
    addBundleIDs(from: urls)
    return true
  }

  // MARK: Private

  // 內部（含測試）可及：供直接驅動表格選取與按鈕動作。
  let tblClients: NSTableView
  let btnRemove: NSButton
  private var clientsList: [String]

  private static func makeTableView(columnWidth: CGFloat) -> NSTableView {
    let tableView = NSTableView()
    let column = NSTableColumn(
      identifier: NSUserInterfaceItemIdentifier("colAutoASCIIModeClient")
    )
    let cell = NSTextFieldCell()
    cell.font = NSFont.narrowedFont(size: 14)
    cell.lineBreakMode = .byTruncatingTail
    column.dataCell = cell
    column.width = columnWidth
    column.minWidth = 40
    column.maxWidth = 1_000
    column.resizingMask = [.autoresizingMask, .userResizingMask]
    tableView.addTableColumn(column)
    tableView.headerView = nil
    tableView.rowHeight = 20
    tableView.allowsMultipleSelection = true
    tableView.registerForDraggedTypes([.kUTTypeFileURL])
    return tableView
  }

  private static func makeScrollView(for tableView: NSTableView, width: CGFloat) -> NSScrollView {
    let scrollView = NSScrollView()
    scrollView.documentView = tableView
    scrollView.hasVerticalScroller = true
    scrollView.autohidesScrollers = true
    scrollView.borderType = .bezelBorder
    scrollView.frame = NSRect(x: 0, y: 0, width: width, height: 140)
    return scrollView
  }

  private static func makeSmallButton(_ key: String) -> NSButton {
    let button = AKButton(key, target: nil, action: nil)
    button.controlSize(.small).withNarrowedFont(size: NSFont.smallSystemFontSize)
    return button
  }

  private func configureButtons(
    btnAdd: NSButton,
    btnSelect: NSButton,
    btnRemove: NSButton,
    tableView: NSTableView
  ) {
    btnAdd.target = self
    btnAdd.action = #selector(btnAddClicked(_:))
    btnSelect.target = self
    btnSelect.action = #selector(btnSelectAppClicked(_:))
    btnRemove.target = self
    btnRemove.action = #selector(btnRemoveClicked(_:))
    btnRemove.isEnabled = false
    tableView.dataSource = self
    tableView.delegate = self
  }

  private func reloadFromPrefs() {
    clientsList = AutoASCIIModeClientList.normalize(PrefMgr.shared.autoASCIIModeClients)
    tblClients.reloadData()
    updateRemoveButton()
  }

  private func updateRemoveButton() {
    let selected = tblClients.selectedRowIndexes
    btnRemove.isEnabled = selected.contains(where: { $0 < clientsList.count })
  }

  private func applyNewList(_ newList: [String]) {
    PrefMgr.shared.autoASCIIModeClients = AutoASCIIModeClientList.normalize(newList)
    reloadFromPrefs()
  }

  private func addBundleIDs(from urls: [URL]) {
    var current = PrefMgr.shared.autoASCIIModeClients
    for url in urls {
      if url.pathExtension == "app", let identifier = Bundle(url: url)?.bundleIdentifier {
        current = AutoASCIIModeClientList.adding([identifier], to: current)
      } else {
        CtlSettingsCocoa.shared?.window.callAlert(
          title: "i18n:ErrorMessage.InvalidAppBundle".i18n,
          text: url.path + "\n\n" + "i18n:Common.PleaseTryAgain".i18n
        )
      }
    }
    applyNewList(current)
  }

  @objc
  private func btnAddClicked(_: Any) {
    let alert = NSAlert()
    alert.messageText = "i18n:ClientManager.EnterBundleIdentifier".i18n
    alert.informativeText = "i18n:PhraseEditor.OneRecordPerLine".i18n
    alert.addButton(withTitle: "i18n:Common.OK".i18n)
    alert.addButton(withTitle: "i18n:Common.Cancel".i18n)

    let scrollview = NSScrollView(frame: NSRect(x: 0, y: 0, width: 370, height: 200))
    scrollview.hasVerticalScroller = true
    let textView = NSTextView(frame: scrollview.contentView.bounds)
    textView.minSize = NSSize(width: 0, height: scrollview.contentSize.height)
    textView.maxSize = NSSize(
      width: Double.greatestFiniteMagnitude, height: Double.greatestFiniteMagnitude
    )
    textView.isVerticallyResizable = true
    textView.isHorizontallyResizable = false
    textView.autoresizingMask = [.width]
    textView.textContainer?.widthTracksTextView = true
    scrollview.documentView = textView

    let existing = Set(PrefMgr.shared.autoASCIIModeClients)
    let recentClients = SettingsUIHost.shared.recentClientBundleIdentifiers().keys
      .filter { !existing.contains($0) }
    textView.string = recentClients.sorted().joined(separator: "\n")
    alert.accessoryView = scrollview

    let handleResult: (NSApplication.ModalResponse) -> Void = { [weak self] response in
      guard response == .alertFirstButtonReturn, let self else { return }
      let lines = textView.string.components(separatedBy: "\n")
      self.applyNewList(AutoASCIIModeClientList.adding(lines, to: self.clientsList))
    }
    if let window = CtlSettingsCocoa.shared?.window {
      alert.beginSheetModal(for: window, completionHandler: handleResult)
    } else {
      handleResult(alert.runModal())
    }
  }

  @objc
  private func btnSelectAppClicked(_: Any) {
    let panel = NSOpenPanel()
    panel.title = "i18n:Settings.ChooseTargetAppBundle".i18n
    panel.allowsMultipleSelection = true
    panel.allowedContentTypes = [.applicationBundle]
    panel.allowsOtherFileTypes = false
    panel.canChooseFiles = true
    panel.canChooseDirectories = false
    let handleResult: (NSApplication.ModalResponse) -> Void = { [weak self] response in
      guard response == .OK else { return }
      self?.addBundleIDs(from: panel.urls)
    }
    if let window = CtlSettingsCocoa.shared?.window {
      panel.beginSheetModal(for: window, completionHandler: handleResult)
    } else {
      handleResult(panel.runModal())
    }
  }

  @objc
  private func btnRemoveClicked(_: Any) {
    let selectedStrings = Set(
      tblClients.selectedRowIndexes.compactMap { row in
        clientsList.indices.contains(row) ? clientsList[row] : nil
      }
    )
    applyNewList(AutoASCIIModeClientList.removing(selectedStrings, from: clientsList))
    tblClients.deselectAll(nil)
    updateRemoveButton()
  }

  private func validateAppBundlesDrop(neta info: NSDraggingInfo) -> [URL]? {
    let options: [NSPasteboard.ReadingOptionKey: Any] = [
      .urlReadingFileURLsOnly: true,
      .urlReadingContentsConformToTypes: [NSPasteboard.PasteboardType.kUTTypeAppBundle]
    ]
    guard let urls = info.draggingPasteboard.readObjects(
      forClasses: [NSURL.self],
      options: options
    ) as? [URL], !urls.isEmpty else {
      return nil
    }
    return urls
  }
}
