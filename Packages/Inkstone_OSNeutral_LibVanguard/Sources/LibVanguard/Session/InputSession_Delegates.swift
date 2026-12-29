// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation
import SwiftExtension

// MARK: - Session + SessionProtocol

extension SessionProtocol {
  public var clientMitigationLevel: Int {
    var result = prefs.securityHardenedCompositionBuffer ? 2 : 0
    if isClientElectronBased {
      let newVal = prefs.alwaysUsePCBWithElectronBasedClients ? 2 : 1
      result = Swift.max(newVal, result)
    }
    let toMitigate = prefs.clientsIMKTextInputIncapable[clientBundleIdentifier]
    if let toMitigate = toMitigate {
      let mitigationValue = toMitigate ? 2 : 1
      result = Swift.max(mitigationValue, result)
    }
    return result
  }

  public func candidateController() -> CtlCandidateProtocol? { ui?.candidateUI }

  public func performUserPhraseOperation(addToFilter: Bool) -> Bool {
    guard let inputHandler = inputHandler, state.type == .ofMarking else { return false }

    let kvPair = state.data.userPhraseKVPair
    var action = CandidateContextMenuAction.toBoost
    if Self.areWeNerfing { action = .toNerf }
    if addToFilter { action = .toFilter }

    // 清詞對象須於組字器熱重載前取得：POM 建議取自當前組字器。
    let separator = inputHandler.keySeparator.isEmpty
      ? Homa.Assembler.theSeparator
      : inputHandler.keySeparator
    let headReading = kvPair.keyArray.joined(separator: separator)
    var candidateTargets = inputHandler.activePOMCandidateValues()
    if !kvPair.value.isEmpty {
      candidateTargets.append(kvPair.value)
    }
    let uniqueCandidateTargets = Array(Set(candidateTargets.filter { !$0.isEmpty }))

    let outcome = applyUserPhraseOperation(
      using: inputHandler,
      keyArray: kvPair.keyArray,
      value: kvPair.value,
      action: action,
      abortOnWriteFailure: true
    ) { _, valueReversed in
      // 將清詞（bleach）延遲至 asyncOnMain 執行，避免同步 JSON encode + disk write 阻塞 main thread。
      guard !uniqueCandidateTargets.isEmpty || !headReading.isEmpty else { return }
      asyncOnMain {
        if !uniqueCandidateTargets.isEmpty {
          self.host.bleachSpecifiedSuggestions(uniqueCandidateTargets, nil, IMEApp.currentInputMode)
        }
        if !headReading.isEmpty {
          self.host.bleachSpecifiedSuggestions([], [headReading], IMEApp.currentInputMode)
        }
        self.host.bleachSpecifiedSuggestions(
          [valueReversed], nil, IMEApp.currentInputMode.reversed
        )
      }
    }
    return outcome.didWrite
  }
}

// MARK: - UserPhraseOperationOutcome

/// 使用者片語操作（升權／降權／濾除）共用流程之結果。
struct UserPhraseOperationOutcome {
  /// 落盤是否受理（`host.writeUserPhrasesAtOnce` 之回傳值）。
  let didWrite: Bool
  /// 組字器熱重載是否成功；落盤失敗而中止者為 false。
  let didUpdateAssembler: Bool
}

// MARK: - User Phrase Operation Pipeline

extension SessionProtocol {
  /// 使用者片語操作之共用流程（升權／降權／濾除）：
  /// 更新權重 → 落盤 →（落盤受理時）安排控頻查核 → 暫存資料 → 清詞 → 重查組字器節點。
  ///
  /// 標記態之 `performUserPhraseOperation` 與選字窗之 `candidatePairManipulated` 共用本流程，
  /// 兩者僅在下列參數上有所分歧：
  /// - Parameters:
  ///   - inputHandler: 當前輸入調度模組。
  ///   - keyArray: 目標片語之讀音鍵陣列。
  ///   - value: 目標片語之詞值。
  ///   - action: 本次操作（升權／降權／濾除）。
  ///   - abortOnWriteFailure: 落盤失敗時是否立即中止（不暫存資料、不清詞、不重查組字器）。
  ///   - beforeApplyingTemporaryData: 暫存資料前之額外處置；選字窗路徑於單元測試中在此同步重載詞庫。
  ///   - bleach: 清詞動作，接收本次片語之詞值與跨簡繁換寫值，於暫存資料之後、重查組字器之前執行。
  /// - Returns: 落盤受理結果與組字器熱重載結果。
  func applyUserPhraseOperation(
    using inputHandler: Handler,
    keyArray: [String],
    value: String,
    action: CandidateContextMenuAction,
    abortOnWriteFailure: Bool,
    beforeApplyingTemporaryData: () -> Void = {},
    bleach: (_ valueCurrent: String, _ valueReversed: String) -> Void
  ) -> UserPhraseOperationOutcome {
    var userPhrase = UserPhraseInsertable(
      keyArray: keyArray,
      value: value,
      inputMode: inputMode
    )
    userPhrase = host.updateUserPhraseWeight(userPhrase, action)
    let didWrite = host.writeUserPhrasesAtOnce(userPhrase, action == .toFilter)
    if didWrite {
      // 控頻之成效不在這條回呼鏈路上驗（落盤已非同步），故另排一次延後查核。
      schedulePhraseOperationPostCheck(for: userPhrase, action: action)
    }
    guard didWrite || !abortOnWriteFailure else {
      return .init(didWrite: false, didUpdateAssembler: false)
    }
    beforeApplyingTemporaryData()

    let valueCurrent = userPhrase.value
    let valueReversed = host.crossConvert(valueCurrent)

    // 因為上述操作要等語言模組資料重載完成才會生效（除非遞交組字區），
    // 所以先暫時塞入臨時資料記錄，令當前組字器立刻用得上剛寫入的內容。
    // 該臨時資料記錄會在接下來的語言模組資料重載過程中被自動清除。
    inputHandler.currentLM.insertTemporaryData(
      unigram: .init(
        keyArray: userPhrase.keyArray,
        value: userPhrase.value,
        score: userPhrase.weight ?? 0
      ),
      isFiltering: action == .toFilter
    )

    bleach(valueCurrent, valueReversed)

    // 更新組字器內的單元圖資料。
    // 註：如果已經排除的內容是該讀音下唯一的記錄的話，
    // 則該內容的節點會繼續殘留在組字區內，只是無法再重新輸入了。
    // 次序不得顛倒：該更新會清空組字器的查詢快取、並就地重查所有既有節點，
    // 臨時資料記錄必須先入庫，否則本次重查的結果不含剛寫入的詞、也就無從立刻生效。
    let didUpdate = inputHandler.updateUnigramData()
    return .init(didWrite: didWrite, didUpdateAssembler: didUpdate)
  }
}

// MARK: - Session + CtlCandidateDelegate

extension SessionProtocol {
  /// 當前選字窗是否為縱向。（縱排輸入時，只會啟用縱排選字窗。）
  ///
  /// 角色只貢獻「不問偏好亦須縱排」之部分（服務選單）；其餘仍由偏好與縱排輸入決定。
  public var isVerticalCandidateWindow: Bool {
    isVerticalTyping
      || !prefs.useHorizontalCandidateList
      || candidatePanelRole.prefersVertical
  }

  public var isCandidateWindowSingleLine: Bool {
    isVerticalTyping
      || prefs.candidateWindowShowOnlyOneLine
      || candidatePanelRole.prefersSingleLine
  }

  public var localeForFontFallbacks: String {
    switch inputMode {
    case .imeModeCHS: return "zh-Hans"
    case .imeModeCHT: return "zh-Hant"
    default: return ""
    }
  }

  public var clientAccentColor: HSBA? {
    guard prefs.respectClientAccentColor else { return nil }
    guard !host.isAccentColorCustomized() else { return nil }
    // 使用現成的 clientBundleIdentifier（已在 performServerActivation 期間記載）。
    return host.findAccentColor(clientBundleIdentifier)
  }

  public var shouldAutoExpandCandidates: Bool {
    guard !prefs.alwaysExpandCandidateWindow else { return true }
    switch candidatePanelRole {
    case .ofAssociates: return true
    case .ofCandidates:
      guard let candidateUI = ui?.candidateUI else { return false }
      return candidateUI.visible && candidateUI.expanded
    case .ofServiceMenu, .ofSymbolMenu: return state.node.previous != nil
    case .ofFuriousCopilot, .ofNone: return false
    }
  }

  public var isCandidateContextMenuEnabled: Bool {
    // 兩軸各驗：角色是否允許右鍵（窗之頁面契約） × 客體是否不在黑名單（客體政策）。
    // 黑名單不屬角色——它與「這扇窗為什麼存在」無關。
    guard candidatePanelRole.allowsContextMenu else { return false }
    let blacklistedClients: Set<String> = [
      "com.apple.Spotlight",
      "com.raycast.macos",
    ]
    return blacklistedClients.allSatisfy { !clientBundleIdentifier.contains($0) }
  }

  public func getCandidate(at index: Int) -> CandidateInState? {
    guard state.candidates.indices.contains(index) else { return nil }
    return state.candidates[index]
  }

  public func checkIsMacroTokenResult(_ index: Int) -> Bool {
    guard state.isCandidateContainer else { return false }
    guard state.candidates.indices.contains(index) else { return false }
    let target = state.candidates[index]
    let keyChain = target.keyArray.joined(separator: "-")
    let hashKey = "\(keyChain)\t\(target.value)".hashValue
    let result = Set(currentLexicon.inputTokenHashesArray).contains(hashKey)
    if result { host.soundBuzz() }
    return result
  }

  public func candidateToolTip(shortened: Bool) -> String {
    switch candidatePanelRole.tooltipStyle() {
    case .none: return ""
    case .associates:
      return shortened ? "⇧" : "i18n:StateOfInputting.Tooltip.HoldShiftChooseAssociates".i18n
    case .furiousCopilot:
      // 狂拼 copilot 候選窗：就地選字需 Shift＋選字鍵（IH117C 語義不變）。
      // 該窗常駐於 Inputting 狀態、與 tooltip 窗重疊，故以專屬 Shift 提示取代。
      return "i18n:CandidateWindow.Tooltip.HoldShiftToSelect".i18n
    case .serviceMenu:
      return shortened ? "🌎" : "🌎 " + "i18n:Menu.ServiceMenu".i18n
    }
  }

  /// 狂打 copilot 候選窗的「未完成讀音」顯示資料（選字窗頂部 pane 用；nullable）。
  /// 由 data provider 這一側決定何時提供：僅在狂打 copilot 候選窗顯示、且注拼槽尚有
  /// 未固化之讀音素材時回傳該素材；其餘場合一律 nil（選字窗側隱藏頂部 pane）。
  /// 自 P184 起，狂拼模式的讀音回顯由底部反查欄位移交此專用資料源
  /// （原回顯為 tooltip 因與候選窗重疊而被抑制時的敲鍵內容唯一可見管道）。
  /// 素材之取得（拼音字母流／注音音節）與其**顯示字串之組裝**（中英混合輸入回退並存時
  /// 之「原文 → 讀音」）一律交由 `InputHandlerProtocol` 分流，本處與 `MockSession` 皆只做
  /// 轉發，以免同一份判準兩處各自演化。
  /// - Note: **雙拼之待配首鍵**亦屬「未完成讀音」：彼時碼未成、素材住翻譯狀態機而非注拼槽，
  ///   然雙拼之音節恆為兩鍵，故首鍵即待確認之讀音（事主 2026-10-14 裁定）——
  ///   `isFuriousCopilotCandidateWindowVisible` 於該拍即成立，窗頂 pane 之資料源
  ///   （「原始碼 → 全等碼義」）與其顯示字串之組裝一併由 `InputHandlerProtocol` 處置。
  public var unfinishedReading: String? {
    // 頂部 pane 是否在場，是角色之頁面契約（`showsTopCaptionPane`）；素材則由 handler 分流。
    guard candidatePanelRole.showsTopCaptionPane else { return nil }
    return inputHandler?.furiousFrontUnfinishedReadingForDisplay
  }

  @discardableResult
  public func reverseLookup(for value: String) -> [String] {
    // Reverse lookup in the candidate panel is no longer supported.
    []
  }

  public func candidatePairs() -> [CandidateInState] {
    if !state.isCandidateContainer || state.candidates.isEmpty { return [] }
    return state.candidates
  }

  public func candidatePairHighlightChanged(at theIndex: Int?) {
    guard let inputHandler = inputHandler else { return }
    guard state.highlightedCandidateIndex != theIndex else { return }
    state.highlightedCandidateIndex = theIndex
    guard state.isCandidateContainer, let theIndex else { return }
    // 狂拼 copilot 窗：高亮即時反映到組字區（scratch 預覽、不計 POM、不動真組字器）。
    if isFuriousCopilotCandidateWindowVisible,
       (0 ..< state.candidates.count).contains(theIndex) {
      let candidate = state.candidates[theIndex]
      inputHandler.furiousHighlightOverride = candidate
      inputHandler.previewFuriousHighlightedCandidate(candidate)
      return
    }
    switch state.type {
    case .ofCandidates where (0 ..< state.candidates.count).contains(theIndex):
      inputHandler.previewCurrentCandidateAtCompositionBuffer()
    case .ofSymbolTable where (0 ..< state.node.members.count).contains(theIndex):
      let node = state.node.members[theIndex]
      if node.members.isEmpty {
        state.data.displayTextSegments = [node.name] // 會同步更新 `displayedText`。
        state.data.cursor = node.name.count
        state.data.marker = state.data.cursor
      } else {
        state.data.displayTextSegments.removeAll() // 會同步更新 `displayedText`。
        state.data.cursor = 0
        state.data.marker = 0
      }
      updateCompositionBufferDisplay()
    default: break
    }

    voiceOverTask: if voiceOverIsOn() {
      let narratable = currentLexicon.prepareCandidateNarrationPair(state)
      guard let narratable else { break voiceOverTask }
      host.narrate(narratable.readingToNarrate)
    }
  }

  public func candidatePairSelectionConfirmed(at index: Int) {
    guard let inputHandler = inputHandler else { return }
    guard state.isCandidateContainer else { return }
    switch state.type {
    case .ofSymbolTable where (0 ..< state.node.members.count).contains(index):
      let node = state.node.members[index]
      if !node.members.isEmpty {
        switchState(.ofSymbolTable(node: node))
      } else if let serviceNode = node.asServiceMenuNode {
        switch serviceNode.service.value {
        case let .url(theURL):
          // 雖然 Safari 理論上是啟動速度最快的，但這裡還是尊重一下使用者各自電腦內的偏好設定好了。
          host.openURL(theURL)
        case .selector:
          if let response = host.responseFromSelector(serviceNode.service) {
            host.setPasteboardString(response)
            host
              .notify("i18n:candidateServiceMenu.selectorResponse.succeeded".i18n)
          } else {
            callError("4DFDC487: Candidate Text Service Selector Responsiveness Failure.")
            host.notify("i18n:candidateServiceMenu.selectorResponse.failed".i18n)
          }
        }
        switchState(.ofAbortion())
      } else {
        switchState(.ofCommitting(textToCommit: node.name))
      }
    case .ofCandidates where (0 ..< state.candidates.count).contains(index):
      let selectedValue = state.candidates[index]
      let selectionLocation = inputHandler.actualNodeCursorPosition
      // 注音狂打：由 copilot 窗交棒後併入之簡拼整詞候選須走狂打之套用路徑——其 keyArray 與
      // 組字器鍵鏈不同源，普通路徑之 consolidateNode／overrideCandidate 會靜默落空。
      if inputHandler.confirmFuriousAbbreviatedCandidateFromStandardWindow(selectedValue) {
        switchState(inputHandler.generateStateOfInputting())
        return
      }
      if inputHandler.splitPairedPunctuationIfNeeded(
        candidate: selectedValue, at: selectionLocation
      ) {
        inputHandler.assembler.protectSpan(
          at: selectionLocation, length: 2, matching: selectedValue.value
        )
        inputHandler.commitOverflownCompositionAsIntermediateIfNeeded()
        switchState(inputHandler.generateStateOfInputting())
        return
      }
      let syncLocation = selectionLocation
      inputHandler.consolidateNode(
        candidate: selectedValue,
        respectCursorPushing: true,
        preConsolidate: prefs.consolidateContextOnCandidateSelection,
        skipObservation: !prefs.fetchSuggestionsFromPerceptionOverrideModel,
        explicitlyChosen: true
      )
      inputHandler.synchronizePairedPunctuationIfNeeded(at: syncLocation)
      inputHandler.assembler.protectSpan(
        matching: selectedValue.value,
        near: syncLocation,
        lengthHint: selectedValue.keyArray.count
      )
      switchState(inputHandler.generateStateOfInputting())
    case .ofAssociates where (0 ..< state.candidates.count).contains(index):
      let selectedValue = state.candidates[index]
      var result: State = .ofEmpty()
      defer { switchState(result) } // 這是最終輸出結果。
      switchState(.ofCommitting(textToCommit: selectedValue.value))
      guard prefs.associatedPhrasesEnabled else { return }
      // 此時是關聯詞語選字模式，所以「selectedValue.value」必須只保留最後一個字。
      // 不然的話，一旦你選中了由多個字組成的聯想候選詞，則連續聯想會被打斷。
      guard let valueKept = selectedValue.value.last?.description else { return }
      let associates = inputHandler.generateStateOfAssociates(
        withPair: .init(keyArray: selectedValue.keyArray, value: valueKept)
      )
      if !associates.candidates.isEmpty { result = associates }
    case .ofInputting where (0 ..< state.candidates.count).contains(index):
      // 狂打 copilot 窗：前方候選就地選字（滑鼠點選／Shift+選字鍵亦走這裡）。
      // 使用者顯式選字＝符合 POM 記憶的明確意志，故傳入 memorizePOM: true。
      // 用 copilot 之閘而非 `isFuriousTypingModeEffective`：回退與注音狂打並存時後者為真、
      // 而本窗仍可顯示（見 `isFuriousCopilotEligible`）。
      guard inputHandler.isFuriousCopilotEligible else { return }
      let selectedValue = state.candidates[index]
      inputHandler.confirmFuriousFrontCandidate(selectedValue, memorizePOM: true)
      switchState(inputHandler.generateStateOfInputting())
      return
    default: return
    }
  }

  public func candidatePairContextMenuActionTriggered(
    at index: Int, action: CandidateContextMenuAction
  ) {
    guard isCandidateContextMenuEnabled else { return }
    candidatePairManipulated(at: index, action: action)
  }

  public func candidatePairManipulated(
    at index: Int,
    action: CandidateContextMenuAction
  ) {
    guard let inputHandler = inputHandler else { return }

    let rawPair = state.candidates[index]
    let outcome = applyUserPhraseOperation(
      using: inputHandler,
      keyArray: rawPair.keyArray,
      value: rawPair.value,
      action: action,
      abortOnWriteFailure: false,
      beforeApplyingTemporaryData: {
        // 直接同步重載目前使用中的語言模組，以避免單元測試時不同 LM 實例之間資料不同步。
        guard OSUtils.isRunningUnitTests else { return }
        let phrasesPath = host.userDictDataURL(inputMode, .thePhrases).path
        if action == .toFilter {
          inputHandler.currentLM.reloadUserFilterDirectly(
            path: host.userDictDataURL(inputMode, .theFilter).path
          )
        } else {
          inputHandler.currentLM.loadUserPhrasesData(path: phrasesPath, filterPath: nil)
        }
      }
    ) { valueCurrent, valueReversed in
      // 開始針對使用者漸退模組的清詞處理
      host.bleachSpecifiedSuggestions([valueCurrent], nil, IMEApp.currentInputMode)
      host.bleachSpecifiedSuggestions(
        [valueReversed], nil, IMEApp.currentInputMode.reversed
      )
    }

    let succeeded = outcome.didWrite
    let updateResult = outcome.didUpdateAssembler
    var newState: State =
      updateResult
        ? inputHandler.generateStateOfCandidates(dodge: false)
        : .ofCommitting(textToCommit: inputHandler.committableDisplayText(sansReading: true))
    newState.tooltipDuration = 1.85
    var tooltipMessage = ""
    switch action {
    case .toBoost:
      newState.data.tooltipColorState = .normal
      tooltipMessage = succeeded
        ? "i18n:PhraseOperation.BoostCandidateSucceeded"
        : "i18n:PhraseOperation.BoostCandidateFailed"
    case .toNerf:
      newState.data.tooltipColorState = .succeeded
      tooltipMessage = succeeded
        ? "i18n:PhraseOperation.NerfCandidateSucceeded"
        : "i18n:PhraseOperation.NerfCandidateFailed"
    case .toFilter:
      newState.data.tooltipColorState = .warning
      tooltipMessage = succeeded
        ? "i18n:PhraseOperation.FilterCandidateSucceeded"
        : "i18n:PhraseOperation.FilterCandidateFailed"
    }
    if !succeeded { newState.data.tooltipColorState = .redAlert }
    newState.tooltip = tooltipMessage.i18n
    switchState(newState)
  }
}

extension SessionProtocol {
  // 0: Always Off, 1: Always On, 2: Only When VoiceOver is On
  private func voiceOverIsOn() -> Bool {
    switch prefs.candidateNarrationToggleType {
    case 1: return true
    case 2: return host.isVoiceOverEnabled()
    default: return false
    }
  }
}
