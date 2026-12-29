import AppKit
import CoreText
import Shared_DarwinImpl

// MARK: - PopupUITextLayout

package enum PopupUITextLayout {
  /// 浮動窗文字視景的統一內距。
  package static var textPadding: CGFloat {
    ceil(NSFont.systemFontSize / 2)
  }

  /// 建立浮動窗文字用的段落樣式。
  /// - Parameters:
  ///   - font: 文字字型，決定直書時的行高與行距。
  ///   - isVertical: 是否為直書排版。
  ///   - alignment: 對齊方式；nil 時保留 `NSParagraphStyle` 預設值。
  package static func paragraphStyle(
    font: NSFont,
    isVertical: Bool,
    alignment: NSTextAlignment? = nil
  )
    -> NSParagraphStyle {
    let style = NSMutableParagraphStyle()
    if let alignment {
      style.alignment = alignment
    }
    style.lineBreakMode = .byClipping
    if isVertical {
      let lineHeight = font.pointSize * 1.1
      style.minimumLineHeight = lineHeight
      style.maximumLineHeight = lineHeight
      style.lineSpacing = -font.pointSize * 0.1
    }
    return style
  }

  /// 以 Core Text 縱向繪製屬性字串（翻轉座標系後以 `rightToLeft` 推進）。
  /// - Parameters:
  ///   - attributedText: 欲繪製的屬性字串。
  ///   - point: 繪製原點（已翻轉的視圖座標）。
  ///   - textSize: 文字區塊尺寸（寬高皆至少為 1）。
  ///   - boundsHeight: 視圖高度，用於翻轉繪圖座標系。
  package static func drawVertical(
    attributedText: NSAttributedString,
    at point: CGPoint,
    textSize: CGSize,
    boundsHeight: CGFloat
  ) {
    guard let context = NSGraphicsContext.current?.cgContext,
          attributedText.length > 0 else { return }

    let textWidth = max(textSize.width, 1)
    let textHeight = max(textSize.height, 1)

    let framesetter = CTFramesetterCreateWithAttributedString(attributedText)
    let frameAttributes: [CFString: Any] = [
      kCTFrameProgressionAttributeName: CTFrameProgression.rightToLeft.rawValue,
    ]

    context.saveGState()
    context.textMatrix = .identity
    context.translateBy(x: 0, y: boundsHeight)
    context.scaleBy(x: 1, y: -1)

    let path = CGMutablePath()
    let frameRect = CGRect(
      x: point.x,
      y: boundsHeight - point.y - textHeight,
      width: textWidth,
      height: textHeight
    )
    path.addRect(frameRect)

    let frame = CTFramesetterCreateFrame(
      framesetter,
      CFRangeMake(0, attributedText.length),
      path,
      frameAttributes as CFDictionary
    )
    CTFrameDraw(frame, context)
    context.restoreGState()
  }
}

// MARK: - PopupUITheme

package enum PopupUITheme {
  /// 依 locale 決定之主題回退色：zh-Hans 紅、其餘（含 zh-Hant）藍。
  package static func localeFallbackColor(
    locale: String,
    alpha: CGFloat = 1
  )
    -> NSColor {
    switch locale {
    case "zh-Hans":
      return NSColor(red: 255 / 255, green: 64 / 255, blue: 53 / 255, alpha: alpha)
    default:
      return NSColor(red: 5 / 255, green: 127 / 255, blue: 255 / 255, alpha: alpha)
    }
  }
}

// MARK: - PopupPanel

package enum PopupPanel {
  /// 相對 `max(CGShieldingWindowLevel, kCGPopUpMenuWindowLevel)` 的浮動窗層級。
  package static func level(offset: Int) -> NSWindow.Level {
    NSWindow.Level(
      Int(max(CGShieldingWindowLevel(), kCGPopUpMenuWindowLevel)) + offset
    )
  }

  /// 建立懸浮於選單層之上、透明背景的無邊框面板。
  /// - Parameters:
  ///   - contentRect: 初始內容區域。
  ///   - styleMask: 面板樣式。
  ///   - levelOffset: 相對 `max(CGShieldingWindowLevel, kCGPopUpMenuWindowLevel)` 的層級偏移。
  package static func make(
    contentRect: CGRect,
    styleMask: NSWindow.StyleMask,
    levelOffset: Int
  )
    -> NSPanel {
    let panel = NSPanel(
      contentRect: contentRect, styleMask: styleMask, backing: .buffered, defer: false
    )
    panel.level = level(offset: levelOffset)
    panel.hasShadow = true
    panel.backgroundColor = .clear
    panel.isOpaque = false
    return panel
  }
}

// MARK: - PopupUIVisualEffect

package enum PopupUIVisualEffect {
  /// 依當前系統 UX 等級建立視覺效果視圖：液態玻璃（`NSGlassEffectView`）、
  /// 材質（`NSVisualEffectView`），或無（`.none` 時回傳 nil）。
  package static func makeView() -> NSView? {
    if NSApplication.uxLevel == .liquidGlass,
       let glassClass = NSClassFromString("NSGlassEffectView") as? NSView.Type {
      return glassClass.init()
    }
    if NSApplication.uxLevel != .none {
      return NSVisualEffectView()
    }
    return nil
  }

  /// 依當前系統 UX 等級設定視覺效果視圖的圓角與材質。
  package static func configure(_ view: NSView, cornerRadius: CGFloat) {
    if NSApplication.uxLevel == .liquidGlass,
       let glassClass = NSClassFromString("NSGlassEffectView"),
       view.isKind(of: glassClass) {
      view.setValue(cornerRadius, forKey: "cornerRadius")
      return
    }
    if NSApplication.uxLevel != .none, let resultView = view as? NSVisualEffectView {
      resultView.material = .titlebar
      resultView.blendingMode = .behindWindow
      resultView.state = .active
      resultView.wantsLayer = true
      resultView.layer?.cornerRadius = cornerRadius
      resultView.layer?.masksToBounds = true
    }
  }
}

// MARK: - PopupUICloseAllObserver

/// 訂閱 `Broadcaster.eventForClosingAllPanels` 的共用觀察者。
/// 持有「收合所有面板」請求的 KVO 觀察，並於解構時自動解除。
package final class PopupUICloseAllObserver {
  // MARK: Lifecycle

  package init(onRequest: @escaping @MainActor () -> Void) {
    observation = Broadcaster.shared
      .observe(\.eventForClosingAllPanels, options: [.new]) { _, _ in
        asyncOnMain {
          onRequest()
        }
      }
  }

  deinit {
    mainSync {
      observation?.invalidate()
    }
  }

  // MARK: Private

  private var observation: NSKeyValueObservation?
}
