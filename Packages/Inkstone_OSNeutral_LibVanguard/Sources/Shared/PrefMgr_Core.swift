// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

// MARK: - PrefMgr

public final class PrefMgr: PrefMgrProtocol, Sendable {
  // MARK: Lifecycle

  /// 建立一份綁定於指定儲存後端之偏好管理器。
  ///
  /// 每一項 `@AppProperty` 於此處逐一改綁到 `store`：屬性包裝器之容器於建構時捕獲，
  /// 之後不再改看行程級全域，故不同實例可各自服務不同的後端而不相擾。
  /// - Parameter store: 儲存後端；預設為行程級之 `OSUtils.defaultsStore`。
  public init(
    didAskForSyncingLMPrefs: (() -> ())? = nil,
    didAskForRefreshingSpeechSputnik: (() -> ())? = nil,
    didAskForSyncingShiftKeyDetectorPrefs: (() -> ())? = nil,
    candidateKeyValidator: ((String) -> (String?))? = nil,
    store: any DefaultsStore = OSUtils.defaultsStore
  ) {
    self.didAskForSyncingLMPrefs = didAskForSyncingLMPrefs
    self.didAskForRefreshingSpeechSputnik = didAskForRefreshingSpeechSputnik
    self.didAskForSyncingShiftKeyDetectorPrefs = didAskForSyncingShiftKeyDetectorPrefs
    self.candidateKeyValidator = candidateKeyValidator
    self.store = store
    _isDebugModeEnabled.store = store
    _failureFlagForPOMObservation.store = store
    _candidateServiceMenuContents.store = store
    _respectClientAccentColor.store = store
    _alwaysUsePCBWithElectronBasedClients.store = store
    _securityHardenedCompositionBuffer.store = store
    _checkAbusersOfSecureEventInputAPI.store = store
    _restoreInkstoneAfterSecureInput.store = store
    _securityAgentSessionBootedAt.store = store
    _securityAgentSessionHeartbeatAt.store = store
    _securityAgentSessionCleanExitAt.store = store
    _securityAgentAbnormalDeathStreak.store = store
    _disableIMKSwiftServerControllerPruning.store = store
    _disableIMKSwiftEvictedClientInvalidation.store = store
    _disableIMKSwiftClientWrapperTermination.store = store
    _disableIMKSwiftControllerDelayedDeallocation.store = store
    _deltaOfCalendarYears.store = store
    _mostRecentInputMode.store = store
    _checkUpdateAutomatically.store = store
    _useAftermarketCoreLexicon.store = store
    _coreLexiconMMAPEnabled.store = store
    _useExternalReranker.store = store
    _externalRerankerEffectivenessRate.store = store
    _externalRerankerChineseModeBehavior.store = store
    _externalRerankerManifestPath.store = store
    _externalRerankerDisabledClients.store = store
    _replaceSymbolMenuNodeWithUserSuppliedData.store = store
    _userDataFolderSpecified.store = store
    _appleLanguages.store = store
    _keyboardParser4Zhuyin.store = store
    _kanjiConversionPreferences.store = store
    _alphanumericalKeyboardLayout.store = store
    _showModeDescriptionOnActivatingServer.store = store
    _showNotificationsWhenTogglingCapsLock.store = store
    _showNotificationsWhenTogglingShift.store = store
    _specifiedNotifyUIColorScheme.store = store
    _alwaysExpandCandidateWindow.store = store
    _candidateWindowShowOnlyOneLine.store = store
    _shouldAutoReloadUserDataFiles.store = store
    _useRearCursorMode.store = store
    _candidateStateJKHLBehavior.store = store
    _useShiftQuestionToCallServiceMenu.store = store
    _cursorPlacementAfterSelectingCandidate.store = store
    _dodgeInvalidEdgeCandidateCursorPosition.store = store
    _useDynamicCandidateWindowOrigin.store = store
    _useHorizontalCandidateList.store = store
    _minCellWidthForHorizontalMatrix.store = store
    _spaceKeyBehaviorAgainstICB.store = store
    _allowRescoringSingleKanjiCandidates.store = store
    _fetchSuggestionsFromPerceptionOverrideModel.store = store
    _reducePOMLifetimeToNoMoreThan12Hours.store = store
    _useFixedCandidateOrderOnSelection.store = store
    _enforceETenDOSCandidateSequence.store = store
    _autoCorrectReadingCombination.store = store
    _alsoConfirmAssociatedCandidatesByEnter.store = store
    _keepReadingUponCompositionError.store = store
    _upperCaseLetterKeyBehavior.store = store
    _numPadCharInputBehavior.store = store
    _shiftToggleOffTogetherWithCapsLock.store = store
    _bypassNonAppleCapsLockHandling.store = store
    _consolidateContextOnCandidateSelection.store = store
    _preferredRevolverForceLevel.store = store
    _hardenVerticalPunctuations.store = store
    _trimUnfinishedReadingsOnCommit.store = store
    _alwaysShowTooltipTextsHorizontally.store = store
    _clientsIMKTextInputIncapable.store = store
    _showCodePointInCandidateUI.store = store
    _shareAlphanumericalModeStatusAcrossClients.store = store
    _autoSwitchToASCIIModeForSpecifiedClients.store = store
    _autoASCIIModeClients.store = store
    _phraseEditorAutoReloadExternalModifications.store = store
    _classicHaninKeyboardSymbolModeShortcutEnabled.store = store
    _enableCandidateWindowAnimation.store = store
    _disableSegmentedThickUnderlineInMarkingModeForManagedClients.store = store
    _maxCandidateLength.store = store
    _beepSoundPreference.store = store
    _shouldNotFartInLieuOfBeep.store = store
    _filterNonCNSReadingsForCHTInput.store = store
    _filterFactoryKanjisOfNonCurrentInputMode.store = store
    _romanNumeralOutputFormat.store = store
    _currencyNumeralsEnabled.store = store
    _halfWidthPunctuationEnabled.store = store
    _escToCleanInputBuffer.store = store
    _acceptLeadingIntonations.store = store
    _specifyIntonationKeyBehavior.store = store
    _suppressTooltipForIntonationKeyOverrideEvents.store = store
    _specifyShiftBackSpaceKeyBehavior.store = store
    _specifyShiftTabKeyBehavior.store = store
    _specifyShiftSpaceKeyBehavior4CandidateWindow.store = store
    _specifyShiftSpaceKeyBehavior4EmptyState.store = store
    _specifyCmdOptCtrlEnterBehavior.store = store
    _reflectBPMFVSInCompositionBuffer.store = store
    _candidateTextFontName.store = store
    _candidateNarrationToggleType.store = store
    _usingHotKeyAssociates.store = store
    _usingHotKeyCNS.store = store
    _usingHotKeyKanjiConversionMode.store = store
    _usingHotKeyHalfWidthPunctuation.store = store
    _usingHotKeyCurrencyNumerals.store = store
    _usingHotKeyRevLookup.store = store
    _usingHotKeyInputMode.store = store
    _mixedAlphanumericalEnabled.store = store
    _mixedAlnumJudgeReadingsBySequentialRawKeyOrder.store = store
    _enableLatchedAlnumStateInMixedAlnumMode.store = store
    _mixedAlnumCommitEnglishWordWithSpace.store = store
    _furiousTypingEnabled4Zhuyin.store = store
    _userPhrasesDatabaseBypassed.store = store
    _candidateListTextSize.store = store
    _popupCompositionBufferTextSize.store = store
    _readingNarrationCoverage.store = store
    _togglingAlphanumericalModeWithLShift.store = store
    _togglingAlphanumericalModeWithRShift.store = store
    _cns11643Enabled.store = store
    _symbolInputEnabled.store = store
    _suppressFactoryUnigramsOfKanaSyllables.store = store
    _candidateKeys.store = store
    _phraseReplacementEnabled.store = store
    _associatedPhrasesEnabled.store = store
  }

  // MARK: Public

  /// 依當前儲存後端取得共用之 `PrefMgr`：同一後端只會有一份實例，換過後端即換一份實例。
  /// 如此一來，測試把 `OSUtils.defaultsStore` 換成記憶體容器時，拿到的亦是綁定該容器的新實例，
  /// 不會沿用先前那個仍綁著舊後端的實例。
  public static var sharedSansDidSetOps: PrefMgr {
    let store = OSUtils.defaultsStore
    let key = ObjectIdentifier(store as AnyObject)
    return sharedSansDidSetOpsCache.withLock { cache -> PrefMgr in
      if let cached = cache[key] { return cached }
      let made = PrefMgr(store: store)
      cache[key] = made
      return made
    }
  }

  public var didAskForSyncingLMPrefs: (() -> ())?
  public var didAskForRefreshingSpeechSputnik: (() -> ())?
  public var didAskForSyncingShiftKeyDetectorPrefs: (() -> ())?
  public var candidateKeyValidator: ((String) -> String?)?

  /// 本實例所綁定之儲存後端。
  public let store: any DefaultsStore

  // MARK: - Settings (Tier 1)

  @AppProperty(userDef: .kIsDebugModeEnabled)
  public var isDebugModeEnabled: Bool

  @AppProperty(userDef: .kFailureFlagForPOMObservation)
  public var failureFlagForPOMObservation: Bool

  @AppProperty(userDef: .kCandidateServiceMenuContents)
  public var candidateServiceMenuContents: [String]

  @AppProperty(userDef: .kRespectClientAccentColor)
  public var respectClientAccentColor: Bool

  @AppProperty(userDef: .kAlwaysUsePCBWithElectronBasedClients)
  public var alwaysUsePCBWithElectronBasedClients: Bool

  @AppProperty(userDef: .kSecurityHardenedCompositionBuffer)
  public var securityHardenedCompositionBuffer: Bool

  @AppProperty(userDef: .kCheckAbusersOfSecureEventInputAPI)
  public var checkAbusersOfSecureEventInputAPI: Bool

  @AppProperty(userDef: .kRestoreInkstoneAfterSecureInput)
  public var restoreInkstoneAfterSecureInput: Bool

  @AppProperty(userDef: .kSecurityAgentSessionBootedAt)
  public var securityAgentSessionBootedAt: Double

  @AppProperty(userDef: .kSecurityAgentSessionHeartbeatAt)
  public var securityAgentSessionHeartbeatAt: Double

  @AppProperty(userDef: .kSecurityAgentSessionCleanExitAt)
  public var securityAgentSessionCleanExitAt: Double

  @AppProperty(userDef: .kSecurityAgentAbnormalDeathStreak)
  public var securityAgentAbnormalDeathStreak: Int

  @AppProperty(userDef: .kDisableIMKSwiftServerControllerPruning)
  public var disableIMKSwiftServerControllerPruning: Bool

  @AppProperty(userDef: .kDisableIMKSwiftEvictedClientInvalidation)
  public var disableIMKSwiftEvictedClientInvalidation: Bool

  @AppProperty(userDef: .kDisableIMKSwiftClientWrapperTermination)
  public var disableIMKSwiftClientWrapperTermination: Bool

  @AppProperty(userDef: .kDisableIMKSwiftControllerDelayedDeallocation)
  public var disableIMKSwiftControllerDelayedDeallocation: Bool

  @AppProperty(userDef: .kDeltaOfCalendarYears)
  public var deltaOfCalendarYears: Int

  @AppProperty(userDef: .kMostRecentInputMode)
  public var mostRecentInputMode: String

  @AppProperty(userDef: .kCheckUpdateAutomatically)
  public var checkUpdateAutomatically: Bool

  @AppProperty(userDef: .kUseAftermarketCoreLexicon)
  public var useAftermarketCoreLexicon: Bool

  @AppProperty(userDef: .kCoreLexiconMMAPEnabled)
  public var coreLexiconMMAPEnabled: Bool

  @AppProperty(userDef: .kUseExternalReranker)
  public var useExternalReranker: Bool

  @AppProperty(userDef: .kExternalRerankerEffectivenessRate)
  public var externalRerankerEffectivenessRate: Int

  @AppProperty(userDef: .kExternalRerankerChineseModeBehavior)
  public var externalRerankerChineseModeBehavior: Int

  @AppProperty(userDef: .kExternalRerankerManifestPath)
  public var externalRerankerManifestPath: String

  @AppProperty(userDef: .kExternalRerankerDisabledClients)
  public var externalRerankerDisabledClients: [String]

  @AppProperty(userDef: .kReplaceSymbolMenuNodeWithUserSuppliedData)
  public var replaceSymbolMenuNodeWithUserSuppliedData: Bool

  @AppProperty(userDef: .kUserDataFolderSpecified)
  public var userDataFolderSpecified: String

  @AppProperty(userDef: .kAppleLanguages)
  public var appleLanguages: [String]

  @AppProperty(userDef: .kKeyboardParser4Zhuyin)
  public var keyboardParser4Zhuyin: Int

  @AppProperty(userDef: .kKanjiConversionPreferences)
  public var kanjiConversionPreferences: Int

  @AppProperty(userDef: .kAlphanumericalKeyboardLayout)
  public var alphanumericalKeyboardLayout: String

  @AppProperty(userDef: .kShowModeDescriptionOnActivatingServer)
  public var showModeDescriptionOnActivatingServer: Bool

  @AppProperty(userDef: .kShowNotificationsWhenTogglingCapsLock)
  public var showNotificationsWhenTogglingCapsLock: Bool

  @AppProperty(userDef: .kShowNotificationsWhenTogglingShift)
  public var showNotificationsWhenTogglingShift: Bool

  @AppProperty(userDef: .kSpecifiedNotifyUIColorScheme)
  public var specifiedNotifyUIColorScheme: Int

  @AppProperty(userDef: .kAlwaysExpandCandidateWindow)
  public var alwaysExpandCandidateWindow: Bool

  @AppProperty(userDef: .kCandidateWindowShowOnlyOneLine)
  public var candidateWindowShowOnlyOneLine: Bool

  @AppProperty(userDef: .kShouldAutoReloadUserDataFiles)
  public var shouldAutoReloadUserDataFiles: Bool

  @AppProperty(userDef: .kUseRearCursorMode)
  public var useRearCursorMode: Bool

  @AppProperty(userDef: .kCandidateStateJKHLBehavior)
  public var candidateStateJKHLBehavior: Int

  @AppProperty(userDef: .kUseShiftQuestionToCallServiceMenu)
  public var useShiftQuestionToCallServiceMenu: Bool

  @AppProperty(userDef: .kCursorPlacementAfterSelectingCandidate)
  public var cursorPlacementAfterSelectingCandidate: Int

  @AppProperty(userDef: .kDodgeInvalidEdgeCandidateCursorPosition)
  public var dodgeInvalidEdgeCandidateCursorPosition: Bool

  @AppProperty(userDef: .kUseDynamicCandidateWindowOrigin)
  public var useDynamicCandidateWindowOrigin: Bool

  @AppProperty(userDef: .kUseHorizontalCandidateList)
  public var useHorizontalCandidateList: Bool

  @AppProperty(userDef: .kMinCellWidthForHorizontalMatrix)
  public var minCellWidthForHorizontalMatrix: Int

  @AppProperty(userDef: .kSpaceKeyBehaviorAgainstICB)
  public var spaceKeyBehaviorAgainstICB: Int

  @AppProperty(userDef: .kAllowRescoringSingleKanjiCandidates)
  public var allowRescoringSingleKanjiCandidates: Bool

  @AppProperty(userDef: .kFetchSuggestionsFromPerceptionOverrideModel)
  public var fetchSuggestionsFromPerceptionOverrideModel: Bool

  @AppProperty(userDef: .kReducePOMLifetimeToNoMoreThan12Hours)
  public var reducePOMLifetimeToNoMoreThan12Hours: Bool

  @AppProperty(userDef: .kUseFixedCandidateOrderOnSelection)
  public var useFixedCandidateOrderOnSelection: Bool

  @AppProperty(userDef: .kEnforceETenDOSCandidateSequence)
  public var enforceETenDOSCandidateSequence: Bool

  @AppProperty(userDef: .kAutoCorrectReadingCombination)
  public var autoCorrectReadingCombination: Bool

  @AppProperty(userDef: .kAlsoConfirmAssociatedCandidatesByEnter)
  public var alsoConfirmAssociatedCandidatesByEnter: Bool

  @AppProperty(userDef: .kKeepReadingUponCompositionError)
  public var keepReadingUponCompositionError: Bool

  @AppProperty(userDef: .kUpperCaseLetterKeyBehavior)
  public var upperCaseLetterKeyBehavior: Int

  @AppProperty(userDef: .kNumPadCharInputBehavior)
  public var numPadCharInputBehavior: Int

  @AppProperty(userDef: .kShiftToggleOffTogetherWithCapsLock)
  public var shiftToggleOffTogetherWithCapsLock: Bool

  @AppProperty(userDef: .kBypassNonAppleCapsLockHandling)
  public var bypassNonAppleCapsLockHandling: Bool

  @AppProperty(userDef: .kConsolidateContextOnCandidateSelection)
  public var consolidateContextOnCandidateSelection: Bool

  @AppProperty(userDef: .kPreferredRevolverForceLevel)
  public var preferredRevolverForceLevel: Int

  @AppProperty(userDef: .kHardenVerticalPunctuations)
  public var hardenVerticalPunctuations: Bool

  @AppProperty(userDef: .kTrimUnfinishedReadingsOnCommit)
  public var trimUnfinishedReadingsOnCommit: Bool

  @AppProperty(userDef: .kAlwaysShowTooltipTextsHorizontally)
  public var alwaysShowTooltipTextsHorizontally: Bool

  @AppProperty(userDef: .kClientsIMKTextInputIncapable)
  public var clientsIMKTextInputIncapable: [String: Bool]

  @AppProperty(userDef: .kShowCodePointInCandidateUI)
  public var showCodePointInCandidateUI: Bool

  @AppProperty(userDef: .kShareAlphanumericalModeStatusAcrossClients)
  public var shareAlphanumericalModeStatusAcrossClients: Bool

  @AppProperty(userDef: .kAutoSwitchToASCIIModeForSpecifiedClients)
  public var autoSwitchToASCIIModeForSpecifiedClients: Bool

  @AppProperty(userDef: .kAutoASCIIModeClients)
  public var autoASCIIModeClients: [String]

  @AppProperty(userDef: .kPhraseEditorAutoReloadExternalModifications)
  public var phraseEditorAutoReloadExternalModifications: Bool

  @AppProperty(userDef: .kClassicHaninKeyboardSymbolModeShortcutEnabled)
  public var classicHaninKeyboardSymbolModeShortcutEnabled: Bool

  // MARK: - Settings (Tier 2)

  @AppProperty(userDef: .kEnableCandidateWindowAnimation)
  public var enableCandidateWindowAnimation: Bool

  @AppProperty(userDef: .kDisableSegmentedThickUnderlineInMarkingModeForManagedClients)
  public var disableSegmentedThickUnderlineInMarkingModeForManagedClients: Bool

  // MARK: - Settings (Tier 3)

  @AppProperty(userDef: .kMaxCandidateLength)
  public var maxCandidateLength: Int

  @AppProperty(userDef: .kBeepSoundPreference)
  public var beepSoundPreference: Int

  @AppProperty(userDef: .kShouldNotFartInLieuOfBeep)
  public var shouldNotFartInLieuOfBeep: Bool

  @AppProperty(userDef: .kFilterNonCNSReadingsForCHTInput)
  public var filterNonCNSReadingsForCHTInput: Bool

  @AppProperty(userDef: .kFilterFactoryKanjisOfNonCurrentInputMode)
  public var filterFactoryKanjisOfNonCurrentInputMode: Bool

  @AppProperty(userDef: .kRomanNumeralOutputFormat)
  public var romanNumeralOutputFormat: Int

  @AppProperty(userDef: .kCurrencyNumeralsEnabled)
  public var currencyNumeralsEnabled: Bool

  @AppProperty(userDef: .kHalfWidthPunctuationEnabled)
  public var halfWidthPunctuationEnabled: Bool

  @AppProperty(userDef: .kEscToCleanInputBuffer)
  public var escToCleanInputBuffer: Bool

  @AppProperty(userDef: .kAcceptLeadingIntonations)
  public var acceptLeadingIntonations: Bool

  @AppProperty(userDef: .kSpecifyIntonationKeyBehavior)
  public var specifyIntonationKeyBehavior: Int

  @AppProperty(userDef: .kSuppressTooltipForIntonationKeyOverrideEvents)
  public var suppressTooltipForIntonationKeyOverrideEvents: Bool

  @AppProperty(userDef: .kSpecifyShiftBackSpaceKeyBehavior)
  public var specifyShiftBackSpaceKeyBehavior: Int

  @AppProperty(userDef: .kSpecifyShiftTabKeyBehavior)
  public var specifyShiftTabKeyBehavior: Bool

  @AppProperty(userDef: .kSpecifyShiftSpaceKeyBehavior4CandidateWindow)
  public var specifyShiftSpaceKeyBehavior4CandidateWindow: Bool

  @AppProperty(userDef: .kSpecifyShiftSpaceKeyBehavior4EmptyState)
  public var specifyShiftSpaceKeyBehavior4EmptyState: Bool

  @AppProperty(userDef: .kSpecifyCmdOptCtrlEnterBehavior)
  public var specifyCmdOptCtrlEnterBehavior: Int

  @AppProperty(userDef: .kReflectBPMFVSInCompositionBuffer)
  public var reflectBPMFVSInCompositionBuffer: Bool

  // MARK: - Optional settings

  @AppProperty(userDef: .kCandidateTextFontName)
  public var candidateTextFontName: String

  @AppProperty(userDef: .kCandidateNarrationToggleType)
  public var candidateNarrationToggleType: Int

  // MARK: - Keyboard HotKey Enable / Disable

  @AppProperty(userDef: .kUsingHotKeyAssociates)
  public var usingHotKeyAssociates: Bool

  @AppProperty(userDef: .kUsingHotKeyCNS)
  public var usingHotKeyCNS: Bool

  @AppProperty(userDef: .kUsingHotKeyKanjiConversionMode)
  public var usingHotKeyKanjiConversionMode: Bool

  @AppProperty(userDef: .kUsingHotKeyHalfWidthPunctuation)
  public var usingHotKeyHalfWidthPunctuation: Bool

  @AppProperty(userDef: .kUsingHotKeyCurrencyNumerals)
  public var usingHotKeyCurrencyNumerals: Bool

  @AppProperty(userDef: .kUsingHotKeyRevLookup)
  public var usingHotKeyRevLookup: Bool

  @AppProperty(userDef: .kUsingHotKeyInputMode)
  public var usingHotKeyInputMode: Bool

  @AppProperty(userDef: .kMixedAlphanumericalEnabled)
  public var mixedAlphanumericalEnabled: Bool

  @AppProperty(userDef: .kMixedAlnumJudgeReadingsBySequentialRawKeyOrder)
  public var mixedAlnumJudgeReadingsBySequentialRawKeyOrder: Bool

  @AppProperty(userDef: .kEnableLatchedAlnumStateInMixedAlnumMode)
  public var enableLatchedAlnumStateInMixedAlnumMode: Bool

  @AppProperty(userDef: .kMixedAlnumCommitEnglishWordWithSpace)
  public var mixedAlnumCommitEnglishWordWithSpace: Bool

  @AppProperty(userDef: .kFuriousTypingEnabled4Zhuyin)
  public var furiousTypingEnabled4Zhuyin: Bool

  /// 注音鍵盤排列偏好。
  public var keyboardParser: Int {
    get { keyboardParser4Zhuyin }
    set { keyboardParser4Zhuyin = newValue }
  }

  @AppProperty(userDef: .kUserPhrasesDatabaseBypassed)
  public var userPhrasesDatabaseBypassed: Bool {
    didSet { didAskForSyncingLMPrefs?() }
  }

  @AppProperty(userDef: .kCandidateListTextSize)
  public var candidateListTextSize: Int {
    didSet {
      // 必須確立條件，否則就會是無限迴圈。
      if !(12 ... 196).contains(candidateListTextSize) {
        candidateListTextSize = max(12, min(candidateListTextSize, 196))
      }
    }
  }

  @AppProperty(userDef: .kPopupCompositionBufferTextSize)
  public var popupCompositionBufferTextSize: Int {
    didSet {
      // 必須確立條件，否則就會是無限迴圈。
      if !(18 ... 40).contains(popupCompositionBufferTextSize) {
        popupCompositionBufferTextSize = max(18, min(popupCompositionBufferTextSize, 40))
      }
    }
  }

  @AppProperty(userDef: .kReadingNarrationCoverage)
  public var readingNarrationCoverage: Int {
    didSet { didAskForRefreshingSpeechSputnik?() }
  }

  @AppProperty(userDef: .kTogglingAlphanumericalModeWithLShift)
  public var togglingAlphanumericalModeWithLShift: Bool {
    didSet { didAskForSyncingShiftKeyDetectorPrefs?() }
  }

  @AppProperty(userDef: .kTogglingAlphanumericalModeWithRShift)
  public var togglingAlphanumericalModeWithRShift: Bool {
    didSet { didAskForSyncingShiftKeyDetectorPrefs?() }
  }

  @AppProperty(userDef: .kCNS11643Enabled)
  public var cns11643Enabled: Bool {
    didSet { didAskForSyncingLMPrefs?() }
  }

  @AppProperty(userDef: .kSymbolInputEnabled)
  public var symbolInputEnabled: Bool {
    didSet { didAskForSyncingLMPrefs?() }
  }

  @AppProperty(userDef: .kSuppressFactoryUnigramsOfKanaSyllables)
  public var suppressFactoryUnigramsOfKanaSyllables: Bool {
    didSet { didAskForSyncingLMPrefs?() }
  }

  @AppProperty(userDef: .kCandidateKeys)
  public var candidateKeys: String {
    didSet {
      let optimized = candidateKeys.lowercased().deduplicated
      if candidateKeys != optimized { candidateKeys = optimized }
      if candidateKeyValidator?(candidateKeys) != nil {
        candidateKeys = UserDef.kCandidateKeys.stringDefaultValue
      }
    }
  }

  @AppProperty(userDef: .kPhraseReplacementEnabled)
  public var phraseReplacementEnabled: Bool {
    didSet { didAskForSyncingLMPrefs?() }
  }

  @AppProperty(userDef: .kAssociatedPhrasesEnabled)
  public var associatedPhrasesEnabled: Bool {
    didSet { didAskForSyncingLMPrefs?() }
  }

  // MARK: Private

  /// 以儲存後端之身分為鍵之 `PrefMgr` 快取。
  private static let sharedSansDidSetOpsCache = NSMutex<[ObjectIdentifier: PrefMgr]>([:])
}

extension PrefMgr {
  /// Fix Odd Preferences for platform-independent purposes only.
  public func fixOddPreferencesCore() {
    // 自動糾正選字鍵 (利用其 didSet 特性)
    candidateKeys = candidateKeys
    // 注音排列選項糾錯：非法值歸回預設大千排列。
    // 注音側之值域為 0…10，`KeyboardParser(rawValue:)` 對超出者回傳 nil。
    if KeyboardParser(rawValue: keyboardParser4Zhuyin) == nil {
      keyboardParser4Zhuyin = 0
    }
    // 漢字轉換（當代繁體/康熙）的枚舉值糾錯；舊版 JIS 模式的值 2 於此歸零。
    if ![0, 1].contains(kanjiConversionPreferences) {
      kanjiConversionPreferences = 0
    }
    // 其它多元選項參數自動糾錯。
    if ![0, 1, 2].contains(specifyIntonationKeyBehavior) {
      specifyIntonationKeyBehavior = 0
    }
    if ![0, 1, 2].contains(specifyShiftBackSpaceKeyBehavior) {
      specifyShiftBackSpaceKeyBehavior = 0
    }
    if ![0, 1, 2, 3, 4].contains(upperCaseLetterKeyBehavior) {
      upperCaseLetterKeyBehavior = 0
    }
    if ![0, 1, 2].contains(readingNarrationCoverage) {
      readingNarrationCoverage = 0
    }
    if ![0, 1, 2, 3].contains(romanNumeralOutputFormat) {
      romanNumeralOutputFormat = 0
    }
    if ![0, 1, 2, 3, 4, 5, 6].contains(specifyCmdOptCtrlEnterBehavior) {
      specifyCmdOptCtrlEnterBehavior = 0
    }
    if ![0, 1, 2].contains(beepSoundPreference) {
      beepSoundPreference = 2
    }
    if ![0, 1, 2].contains(cursorPlacementAfterSelectingCandidate) {
      cursorPlacementAfterSelectingCandidate = 0
    }
    if ![0, 1, 2].contains(candidateNarrationToggleType) {
      candidateNarrationToggleType = 0
    }
    if ![0, 1, 2].contains(candidateStateJKHLBehavior) {
      candidateStateJKHLBehavior = 0
    }
    if ![0, 1, 2].contains(preferredRevolverForceLevel) {
      preferredRevolverForceLevel = 2
    }
    // 值域以 `UserDef` 之宣告為**唯一正本**（`-1 ... 2`）。
    // - Important: 本處曾硬寫 `![0, 1, 2]` 之白名單，而該鍵之值域於 P294 擴為 `-1 ... 2` 時
    //   漏改此處 ⇒ 使用者選了「插入空白字元（內文組字區）」之後，只要
    //   `InputSession.activateServer()`（每次切換至此輸入法都會跑 `fixOddPreferences()`）
    //   即被靜默改回 1（P241 之同類病灶再現）。改讀 `validNumeralValueRange` 即免於此類漂移。
    if let range = UserDef.kSpaceKeyBehaviorAgainstICB.validNumeralValueRange,
       !range.contains(spaceKeyBehaviorAgainstICB) {
      spaceKeyBehaviorAgainstICB = 1
    }
    // 組句重排模型建議有效度之值域以 `UserDef` 宣告為唯一正本（10…100，預設 100）。
    if let range = UserDef.kExternalRerankerEffectivenessRate.validNumeralValueRange,
       !range.contains(externalRerankerEffectivenessRate) {
      externalRerankerEffectivenessRate = 100
    }
    // 繁簡行為值域（0…4，預設 0＝不刻意限定）。
    if let range = UserDef.kExternalRerankerChineseModeBehavior.validNumeralValueRange,
       !range.contains(externalRerankerChineseModeBehavior) {
      externalRerankerChineseModeBehavior = 0
    }
    migrateDeprecatedSettings()
  }

  private func migrateDeprecatedSettings() {
    // 偏好之落點一律取自注入之儲存後端（生產環境即 `UserDefaults.standard`）：
    // 以往此處直讀 `.standard`，致單元測試之遷移用例實際讀寫使用者真機之偏好檔。
    let defaults: any DefaultsStore = store
    // 移除被刻意作廢的設定。
    defaults.removeObject(forKey: "AllowBoostingSingleKanjiAsUserPhrase")
    // 移除已隨日文功能一併移除的設定。
    defaults.removeObject(forKey: "ShowNotificationsWhenTogglingEisu")
    // 日文介面已退場：若使用者曾把介面語言指定為日文，清除該自訂值、回到跟隨系統。
    if let firstLanguage = defaults.stringArray(forKey: UserDef.kAppleLanguages.rawValue)?
      .first?.lowercased(),
      firstLanguage == "ja" || firstLanguage.hasPrefix("ja-") || firstLanguage.hasPrefix("ja_") {
      defaults.removeObject(forKey: UserDef.kAppleLanguages.rawValue)
    }
    // 遷移舊設定：Shift/Eisu 同步偏好更名為僅限 Shift 側，舊鍵之值原樣承接並移除。
    let legacyShiftToggleKey = "ShiftEisuToggleOffTogetherWithCapsLock"
    if defaults.object(forKey: legacyShiftToggleKey) != nil {
      shiftToggleOffTogetherWithCapsLock = defaults.bool(forKey: legacyShiftToggleKey)
      defaults.removeObject(forKey: legacyShiftToggleKey)
    }
    // 遷移舊設定：JK/HL 選字窗行為。
    if candidateStateJKHLBehavior == 0 {
      let legacyJK = defaults.bool(forKey: "UseJKtoMoveCompositorCursorInCandidateState")
      let legacyHL = defaults.bool(forKey: "UseHLtoMoveCompositorCursorInCandidateState")
      switch (legacyJK, legacyHL) {
      case (true, false): candidateStateJKHLBehavior = 1
      case (false, true): candidateStateJKHLBehavior = 2
      case (true, true): candidateStateJKHLBehavior = 1
      default: break
      }
      if legacyJK || legacyHL {
        defaults.removeObject(forKey: "UseJKtoMoveCompositorCursorInCandidateState")
        defaults.removeObject(forKey: "UseHLtoMoveCompositorCursorInCandidateState")
      }
    }
    // 遷移舊設定：Space 鍵對內文組字區的行為（舊版 Bool → 新版 Int）。
    let oldKey = "ChooseCandidateUsingSpace"
    if let oldValue = defaults.object(forKey: oldKey) {
      // oldValue 非 Bool 則忽略，避免舊版 Int 值被意外覆蓋。
      if let oldBool = oldValue as? Bool {
        if spaceKeyBehaviorAgainstICB == 1 { // 僅在仍為預設值時遷移。
          spaceKeyBehaviorAgainstICB = oldBool ? 1 : 0
        }
      }
      defaults.removeObject(forKey: oldKey)
    }
    // 遷移舊設定：單一 KeyboardParser → 注音槽位。拼音已移除，舊拼音值忽略。
    if let oldParser = defaults.object(forKey: "KeyboardParser") as? Int {
      if oldParser < 100 {
        keyboardParser4Zhuyin = oldParser
      }
      defaults.removeObject(forKey: "KeyboardParser")
    }
    // 遷移舊設定：康熙/JIS 兩個布林 → 漢字轉換枚舉（P153）。
    // JIS 模式已移除：舊康熙開關為真 → 1（康熙）；其餘（含僅開啟舊 JIS 開關者）→ 0（不轉換）。
    if defaults.object(forKey: "ChineseConversionEnabled") != nil
      || defaults.object(forKey: "ShiftJISShinjitaiOutputEnabled") != nil {
      let oldKangXi = defaults.bool(forKey: "ChineseConversionEnabled")
      kanjiConversionPreferences = oldKangXi ? 1 : 0
      defaults.removeObject(forKey: "ChineseConversionEnabled")
      defaults.removeObject(forKey: "ShiftJISShinjitaiOutputEnabled")
    }
    // 遷移舊設定：半形標點熱鍵 pref 更名（"UsingHotKeyHalfWidthASCII" → "UsingHotKeyHalfWidthPunctuation"）。
    // 舊 key 的用戶設定值搬移至新 key（若使用者曾自行調整過熱鍵開關）。
    if defaults.object(forKey: "UsingHotKeyHalfWidthASCII") != nil {
      usingHotKeyHalfWidthPunctuation = defaults.bool(forKey: "UsingHotKeyHalfWidthASCII")
      defaults.removeObject(forKey: "UsingHotKeyHalfWidthASCII")
    }
    // 狂打 pref 現僅保留注音側（`FuriousTypingEnabled4Zhuyin`）；清除舊版拼音狂打鍵。
    defaults.removeObject(forKey: "FuriousTypingEnabled")
    defaults.removeObject(forKey: "FuriousTypingEnabled4Pinyin")
    // 清除已移除之拼音／雙拼設定鍵。
    for removedKey in [
      "KeyboardParser4Pinyin", "KeyboardParser4Dualpin", "PinyinTypingEnabled",
      "DualpinEnabledForPinyinTyping", "DualpinSchemaJSON",
      "ShowHanyuPinyinInCompositionBuffer", "InlineDumpPinyinInLieuOfZhuyin",
      "UsingHotKeyPinyinZhuyinTypingSwitch",
    ] {
      defaults.removeObject(forKey: removedKey)
    }
    // 遷移舊設定：外置原廠辭典 → 副廠核心辭典（P379）。
    // 舊鍵存在即搬值並移除；兩鍵並存時以舊鍵為準（沿 `FuriousTypingEnabled` 等段之既有慣例）。
    // 以「舊鍵存在與否」為閘、處理完即刪，故冪等（本函式於每次 `activateServer()` 執行）。
    let legacyAftermarketKey = "UseExternalFactoryDict"
    if defaults.object(forKey: legacyAftermarketKey) != nil {
      useAftermarketCoreLexicon = defaults.bool(forKey: legacyAftermarketKey)
      defaults.removeObject(forKey: legacyAftermarketKey)
    }
    // 遷移舊設定：組句重排模型繁簡模式由 ...Limit 更名為 ...Behavior（P423）。
    // 舊鍵存在即搬值並移除；兩鍵並存時以舊鍵為準；以舊鍵存在與否為閘，故冪等。
    let legacyRerankChineseModeKey = "ExternalRerankerChineseModeLimit"
    if let legacyRaw = defaults.object(forKey: legacyRerankChineseModeKey) {
      if let legacyValue = legacyRaw as? Int {
        let range = UserDef.kExternalRerankerChineseModeBehavior.validNumeralValueRange ?? 0 ... 4
        externalRerankerChineseModeBehavior = range.contains(legacyValue) ? legacyValue : 0
      }
      defaults.removeObject(forKey: legacyRerankChineseModeKey)
    }
  }
}
