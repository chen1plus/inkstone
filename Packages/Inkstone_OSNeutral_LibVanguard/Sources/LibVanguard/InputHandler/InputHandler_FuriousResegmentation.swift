// (c) 2022 and onwards The vChewing Project (LGPL v3.0 License or later).
// ====================
// This code is released under the SPDX-License-Identifier: `LGPL-3.0-or-later`.

import Foundation

// MARK: - Furious Zhuyin Typing
/// 高亮預覽時把舊 overlay 的主段前綴與 scratch 候選結果合併。
/// 只在兩側步界對齊的共同邊界之前保留 overlay；沒有共同邊界時回 nil（退回 scratch）。
private func mergedFuriousPreviewGrams(
  overlay: Homa.CandidatePath,
  preview: [Homa.GramInPath],
  mainLength: Int
)
  -> [Homa.GramInPath]? {
  var overlayTotal = 0
  var overlayBoundaries = Set<Int>([0])
  for gram in overlay.grams {
    overlayTotal += gram.keyArray.count
    overlayBoundaries.insert(overlayTotal)
  }
  guard overlayTotal == mainLength else { return nil }
  var previewTotal = 0
  var previewBoundaries = Set<Int>([0])
  var affectedStart: Int?
  for gram in preview {
    let length = gram.keyArray.count
    if gram.isExplicit { affectedStart = previewTotal }
    previewTotal += length
    previewBoundaries.insert(previewTotal)
  }
  guard previewTotal >= mainLength else { return nil }
  let cutoff = min(affectedStart ?? mainLength, mainLength)
  let pivot = overlayBoundaries.intersection(previewBoundaries)
    .filter { $0 <= cutoff }.max() ?? 0
  guard pivot > 0 || cutoff == 0 else { return nil }

  var result = [Homa.GramInPath]()
  var cursor = 0
  for gram in overlay.grams {
    let next = cursor + gram.keyArray.count
    guard next <= pivot else { break }
    result.append(gram)
    cursor = next
  }
  guard cursor == pivot else { return nil }
  cursor = 0
  for gram in preview {
    let next = cursor + gram.keyArray.count
    if cursor >= pivot {
      result.append(gram)
    } else if next > pivot {
      return nil
    }
    cursor = next
  }
  guard cursor >= previewTotal else { return nil }
  return result
}



/// 狂拼前方候選套用結果。
enum FuriousFrontApplyOutcome {
  /// 插入失敗（組字器未被變更）。
  case failed
  /// 插入成功但覆寫失敗（組句維持語言模型預設）。
  case inserted
  /// 插入＋覆寫皆成功。
  case overridden
}

extension InputHandlerProtocol {
  /// 狂打模式是否有效：打字方法為注音組字且打字模式為狂注。
  public var isFuriousTypingModeEffective: Bool {
    currentTypingMethod == .factory && typingMode == .zhuyinFuriousTyping
  }

  /// 狂打模式有效且為注音側（注音狂打）；中英混合輸入回退啟用時為假。
  public var isZhuyinFuriousTypingModeEffective: Bool {
    isFuriousTypingModeEffective && !mixedAlnumZhuyinFuriousInEffect
  }

  /// copilot 候選窗與前方預覽是否成立——即狂打之讀音素材確實存在。
  public var isFuriousCopilotEligible: Bool {
    isFuriousTypingModeEffective || mixedAlnumZhuyinFuriousInEffect
  }

  /// 狂打模式有效時，注拼槽內尚未固化之讀音素材（copilot 窗頂部 pane 之資料源）。
  ///
  /// 素材可以住在注拼槽（純狂打），也可以住在混打之 ASCII 緩衝區（中英混合輸入回退＋注音狂打）。
  public var furiousFrontUnfinishedReading: String? {
    guard isFuriousCopilotEligible else { return nil }
    if mixedAlnumZhuyinFuriousInEffect { return mixedAlnumPendingReading }
    guard typingMode == .zhuyinFuriousTyping else { return nil }
    guard composer.isPronounceable else { return nil }
    let zhuyin = composer.getComposition()
    return zhuyin.isEmpty ? nil : zhuyin
  }

  /// 選字窗頂部 pane 之「未完成讀音」顯示字串。
  ///
  /// 中英混合輸入回退與注音狂打並存時，素材住在混打之 ASCII 緩衝區，故顯示「原文 → 讀音」。
  public var furiousFrontUnfinishedReadingForDisplay: String? {
    guard let reading = furiousFrontUnfinishedReading else { return nil }
    guard mixedAlnumZhuyinFuriousInEffect else { return reading }
    let raw = mixedAlphanumericalBuffer
    guard !raw.isEmpty else { return reading }
    return "\(raw) → \(reading)"
  }

  /// 狂打模式有效且注拼槽尚有未固化之讀音素材（前方待確認讀音）。
  public var hasFuriousFrontPending: Bool { furiousFrontUnfinishedReading != nil }

  /// 狂打模式之前方讀音素材是否已全數結算入 main assembler（非狂打模式恆真）。
  /// 未結算時，main assembler 僅反映前綴，不可作為 DOTF rerank 的快照或套用對象。
  public var isFuriousFrontReadingSettledForRerank: Bool {
    !isFuriousCopilotEligible || (!hasFuriousFrontPending && isComposerEmpty)
  }

  func handleFuriousShiftCandidateSelectionIfNeeded(_ input: some InputSignalProtocol) -> Bool {
    guard let session = session else { return false }
    guard input.isShiftHeld, hasFuriousFrontPending,
          session.state.type == .ofInputting, !session.state.candidates.isEmpty
    else { return false }
    let selectionKeyMatched = input.inputTextIgnoringModifiers.map {
      session.selectionKeys.lowercased().contains($0.lowercased())
    } ?? false
    guard selectionKeyMatched else { return false }
    return handleCandidate(input: input, ignoringModifiers: true)
  }

  var furiousZhuyinAbbreviationCandidatesForStandardWindow: [Homa.CandidatePair] {
    guard isZhuyinFuriousTypingModeEffective else { return [] }
    guard let cells = furiousZhuyinAbbreviationCells else { return [] }
    return currentLM.lxQuerier.abbreviatedWordCandidates(keysChopped: cells)
      .map { .init(keyArray: $0.keyArray, value: $0.current) }
  }

  func phonabetCellText(ofKey key: Homa.PossibleKey) -> String? {
    if !key.isMultiple {
      return key.first.count == 1 ? key.first : nil
    }
    guard let toneless = key.allValues.first(where: { $0.count == 1 }),
          key.allValues == Tekkon.makeToneInsensitiveVariants(of: toneless) else { return nil }
    return toneless
  }

  /// 自組字器尾端起、向前收集**單注音鍵**（至多 `limit` 個；遇非單注音鍵即停）。
  ///
  /// 單注音格之連續鏈（含固化後之聲調變體桶）；遇完整音節即停。
  func trailingZhuyinAbbreviationCells(
    of targetAssembler: Homa.Assembler,
    limit: Int
  )
    -> [String] {
    var cells: [String] = []
    for key in targetAssembler.keys.reversed() {
      guard cells.count < limit else { break }
      guard let cell = phonabetCellText(ofKey: key) else { break }
      cells.insert(cell, at: 0)
    }
    return cells
  }

  /// 狂打前方固化：把注拼槽的投機讀音固化進組字器（投機→實體）。
  @discardableResult
  func solidifyFuriousFrontReading() -> Bool {
    guard let furiousContext = furiousFrontContext else { return false }
    let bucket = furiousContext.bucket
    // 注音狂打之簡拼格鏈：以 copilot 之猜測讀音取代格鍵（失敗則照舊插桶）。
    if solidifyZhuyinAbbreviationCells() {
      composer.clear()
      furiousHighlightOverride = nil
      retrievePOMSuggestions(apply: true)
      commitOverflownCompositionAsIntermediateIfNeeded()
      return true
    }
    guard (try? assembler.insertKeyPreservingRerankOverlay(bucket)) != nil else { return false }
    composer.clear()
    if mixedAlnumZhuyinFuriousInEffect { mixedAlnumConfig.resetContent() }
    furiousHighlightOverride = nil
    retrievePOMSuggestions(apply: true)
    commitOverflownCompositionAsIntermediateIfNeeded()
    return true
  }

  private func solidifyZhuyinAbbreviationCells() -> Bool {
    guard let cells = furiousZhuyinAbbreviationCells else { return false }
    // 取查詢之首＝copilot 窗之首選（`abbreviatedWordCandidates` 已按分數降冪）。
    guard let topCandidate = currentLM.lxQuerier.abbreviatedWordCandidates(keysChopped: cells).first,
          !topCandidate.current.isEmpty
    else { return false }
    let wordPair: CandidateInState = (keyArray: topCandidate.keyArray, value: topCandidate.current)
    let cellKeys = trailingZhuyinAbbreviationCells(
      of: assembler, limit: Self.maxZhuyinAbbreviationCells - 1
    )
    guard !cellKeys.isEmpty,
          wordPair.keyArray.count == cellKeys.count + 1,
          zip(cellKeys, wordPair.keyArray).allSatisfy({ $1.hasPrefix($0) })
    else { return false }
    let cellKeysToDrop = cellKeys.count
    var dropped = 0
    while dropped < cellKeysToDrop, (try? assembler.dropKey(direction: .rear)) != nil {
      dropped += 1
    }
    guard dropped == cellKeysToDrop else {
      // 失敗防禦：把已 drop 之格鍵補回（單鍵序列），維持原狀。
      _ = (try? assembler.insertKeys(cellKeys.dropLast(dropped).map { .singleKey($0) }))
      return false
    }
    guard (try? assembler.insertKeys(wordPair.keyArray.map { .singleKey($0) })) != nil else {
      _ = (try? assembler.insertKeys(cellKeys.map { .singleKey($0) }))
      return false
    }
    return true
  }

  @discardableResult
  func applyFuriousFrontCandidate(
    _ candidate: CandidateInState,
    to targetAssembler: Homa.Assembler,
    bucket: [String],
    preservingFuzzyKeys: Bool = false,
    perceptionHandler: ((Homa.PerceptionIntel) -> ())? = nil
  )
    -> FuriousFrontApplyOutcome {
    guard !candidate.value.isEmpty else { return .failed }
    let isBucketPinned = candidate.keyArray == bucket
    var isCrossBoundary = false
    var crossBoundarySpan = 0
    if !isBucketPinned, candidate.keyArray.count >= 2 {
      let span = candidate.keyArray.count - 1
      if targetAssembler.keys.count >= span {
        isCrossBoundary = (0 ..< span).allSatisfy { i in
          targetAssembler.keys[targetAssembler.keys.count - span + i]
            .allValues.contains(candidate.keyArray[i])
        }
        if isCrossBoundary { crossBoundarySpan = span }
      }
    }
    // 首段重合（P165）：候選的「前 k 段讀音」逐位隸屬組字器「最後一鍵」的讀音桶
    // （k ≥ 1 且 k < keyArray.count）。與 isCrossBoundary 互斥：後者需「最後 n-1 鍵」
    // 逐位承接前 n-1 段讀音、組字器鍵數不足 span 時不成立；本路徑僅以單一尾鍵承接。
    // 例：「他媽的」[ㄊㄚ,ㄇㄚ,ㄉㄜ˙] 與尾鍵「他」ㄊㄚ 桶 k=1 重合——若全段插入會
    // 複製「他」→「他他媽的」，本路徑只插入重合段之後的 [ㄇㄚ,ㄉㄜ˙] 再覆寫全詞。
    // 收斂（P169）：k 恆為 1——僅當候選首段 ∈ 尾鍵桶、且第二段不 ∈ 尾鍵桶時生效。
    // 不做 `prefix(while:)` 連續數算：多讀音桶下前兩段同屬一桶時 k 若數到 2，
    // `dropFirst(k)` 的插入鍵數與「anchor-1 起 n 鍵」的覆寫 span 會錯位。
    var leadingOverlapCount = 0
    if !isBucketPinned, !isCrossBoundary, candidate.keyArray.count >= 2,
       let lastKey = targetAssembler.keys.last,
       let firstReading = candidate.keyArray.first,
       lastKey.allValues.contains(firstReading) {
      // 第二段若也 ∈ 尾鍵桶（多讀音桶誤判防線）：不認定為首段重合。
      if candidate.keyArray.count == 2
        || !lastKey.allValues.contains(candidate.keyArray[1]) {
        leadingOverlapCount = 1
      }
    }
    // P260 注音簡拼之**尾段前綴重合**：候選之前 n-1 段讀音，逐位與組字器尾端之 n-1 個
    // **單注音鍵**「前綴相符」（簡拼語義：該鍵係該讀音之起頭，如鍵「ㄍ」之於讀音「ㄍㄡˇ」）。
    // 命中時只插入尾段讀音一枚、覆寫起點退至 `anchor - span`（與跨邊界路徑同構）——
    // 亦即把「尾段單注音鍵 ＋ 注拼槽之當前音節」整段換成該詞之讀音。
    // 註音專屬：拼音側之尾鍵為完整讀音、不存在「鍵是讀音之前綴」之情形，故以模式旗標設閘。
    var abbreviatedOverlapSpan = 0
    var abbreviatedTailKeys: [String] = []
    if isZhuyinFuriousTypingModeEffective, !isBucketPinned, !isCrossBoundary,
       leadingOverlapCount == 0, candidate.keyArray.count >= 2 {
      abbreviatedTailKeys = trailingZhuyinAbbreviationCells(
        of: targetAssembler, limit: Self.maxZhuyinAbbreviationCells - 1
      )
      // 逐位前綴對齊：尾段之每個單注音鍵須為候選對應讀音之起頭（簡拼語義）。
      // 要求「全部尾鍵皆對齊」——若有殘鍵未消費，覆寫 span 會把它留成孤鍵。
      if !abbreviatedTailKeys.isEmpty, candidate.keyArray.count >= abbreviatedTailKeys.count {
        let isPrefixAligned = zip(abbreviatedTailKeys, candidate.keyArray).allSatisfy { key, reading in
          reading.hasPrefix(key)
        }
        if isPrefixAligned { abbreviatedOverlapSpan = abbreviatedTailKeys.count }
      }
    }
    // 目標組字器的游標即新插入 span 的錨點（狂拼語義下位於組字區最前端）。
    let anchor = targetAssembler.cursor
    // P260 注音簡拼之獨立路徑：尾段之單注音鍵係「簡拼前綴」、**不是**該詞之讀音 ⇒
    // 先移除該批尾鍵、再把候選之讀音整段插入，令組字器之鍵鏈恰為該詞之讀音——
    // 語言模組方得為其建立節點（`overrideCandidate` 之 `.withSpecified` 要求目標節點
    // 已含該 keyArray；鍵鏈不符時該覆寫必然落空）。
    if abbreviatedOverlapSpan > 0 {
      var dropped = 0
      while dropped < abbreviatedOverlapSpan,
            (try? targetAssembler.dropKey(direction: .rear)) != nil {
        dropped += 1
      }
      guard dropped == abbreviatedOverlapSpan else { return .failed }
      let keysToInsert = candidate.keyArray.map { Homa.PossibleKey.singleKey($0) }
      guard !keysToInsert.isEmpty,
            (try? targetAssembler.insertKeys(keysToInsert)) != nil else { return .failed }
      let success = (try? targetAssembler.overrideCandidate(
        .init(keyArray: candidate.keyArray, value: candidate.value),
        at: Swift.max(anchor - abbreviatedOverlapSpan, 0),
        type: .withSpecified,
        isExplicitlyOverridden: true,
        enforceRetokenization: true,
        perceptionHandler: perceptionHandler
      )) != nil
      return success ? .overridden : .inserted
    }
    let inserted: Bool
    if preservingFuzzyKeys {
      inserted = (try? targetAssembler.insertKeys([.multipleKeys(bucket)])) != nil
    } else if isCrossBoundary, let tailReading = candidate.keyArray.last {
      inserted = (try? targetAssembler.insertKeys([.singleKey(tailReading)])) != nil
    } else if leadingOverlapCount > 0 {
      inserted = (try? targetAssembler.insertKeys(
        candidate.keyArray.dropFirst(leadingOverlapCount).map { .singleKey($0) }
      )) != nil
    } else if !isBucketPinned, !targetAssembler.keys.isEmpty,
              candidate.keyArray.count > targetAssembler.keys.count + 1 {
      // 收斂（P169）：組字器非空、候選段數大於「組字器鍵數＋注拼槽 1 鍵」的承接上限、
      // 且前三路徑皆不命中（置頂無橫跨／跨邊界鍵數不足／首段不重合）——此時插入完整
      // keyArray 會讓候選與組字器既有鍵讀音重疊（如組字器 [ㄇㄚ桶]＋候選「他媽的」
      // →「嗎他媽的」）。靜默退回、不更動組字器；呼叫端
      // （confirmFuriousFrontCandidate）已有注拼槽復原承接。
      // （組字器為空時不攔截：R2-α 整詞簡拼「ysxb」→「野獸先輩」即為組字器空、
      // 候選多段的合法情境；`isBucketPinned` 時 keyArray 為前方桶本身——keyArray.count
      // 是桶內讀音數、非段數，插入語義為單鍵多讀音，亦不受攔截。）
      inserted = false
    } else {
      let keysToInsert: [Homa.PossibleKey] = candidate.keyArray == bucket
        ? [.multipleKeys(bucket)]
        : candidate.keyArray.map { .singleKey($0) }
      inserted = !keysToInsert.isEmpty && (try? targetAssembler.insertKeys(keysToInsert)) != nil
    }
    guard inserted else { return .failed }
    let overrideAnchor: Int
    if isCrossBoundary {
      overrideAnchor = Swift.max(anchor - crossBoundarySpan, 0)
    } else if leadingOverlapCount > 0 {
      // 首段重合：重合讀音全部落於「最後一鍵」上，覆寫自該鍵起（anchor-1）的 n 鍵 span。
      overrideAnchor = Swift.max(anchor - 1, 0)
    } else {
      overrideAnchor = anchor
    }
    let overrideSucceeded = (try? targetAssembler.overrideCandidate(
      .init(keyArray: candidate.keyArray, value: candidate.value),
      at: overrideAnchor,
      type: .withSpecified,
      isExplicitlyOverridden: true,
      enforceRetokenization: true,
      perceptionHandler: perceptionHandler
    )) != nil
    return overrideSucceeded ? .overridden : .inserted
  }

  /// 狂打 copilot 窗的高亮即時預覽：把候選套用至組字器副本（scratch）並以組句結果
  /// 就地更新 session 的顯示狀態（繞過 switchState，避免選字窗重載）。
  /// 不觸碰真組字器、不計 POM、不清注拼槽。
  public func previewFuriousHighlightedCandidate(_ candidate: CandidateInState) {
    guard let session = session else { return }
    guard let furiousContext = furiousFrontContext else { return }
    let scratch = assembler.copy
    let outcome = applyFuriousFrontCandidate(
      candidate, to: scratch, bucket: furiousContext.bucket
    )
    switch outcome {
    case .failed: return
    case .inserted, .overridden: break
    }
    let rawPreviewGrams = scratch.assembledSentence
    let previewGrams: [Homa.GramInPath] = {
      guard assembler.isRerankOverlayActive,
            let overlay = assembler.rerankOverlay,
            let merged = mergedFuriousPreviewGrams(
              overlay: overlay,
              preview: rawPreviewGrams,
              mainLength: assembler.length
            )
      else { return rawPreviewGrams }
      return merged
    }()
    var theState = session.state
    let previewSegments = previewGrams.values
    theState.data.displayTextSegments = previewSegments
    theState.data.rawDisplayTextSegments = nil
    theState.data.cursor = previewSegments.joined().count
    theState.data.marker = theState.data.cursor
    session.state = theState
    session.updateCompositionBufferDisplay()
  }
}
