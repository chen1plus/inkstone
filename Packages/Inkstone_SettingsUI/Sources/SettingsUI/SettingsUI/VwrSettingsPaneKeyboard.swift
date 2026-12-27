// 本檔為 SwiftUI 專屬；

  import SwiftUI

  // MARK: - VwrSettingsPaneKeyboard

  @available(macOS 14, *)
  public struct VwrSettingsPaneKeyboard: View {
    // MARK: Public

    // MARK: - Main View

    public var body: some View {
      Form {
        Section {
          HStack(alignment: .top) {
            Text("i18n:Settings.SectionQuickSetup".i18n)
            Spacer()
            Button {
              PrefMgr.shared.keyboardParser = 0
            } label: {
              Text("↻ㄅ" + " " + "i18n:KeyboardLayout.DachenTraditional".i18n)
            }
            Button {
              PrefMgr.shared.keyboardParser = 1
            } label: {
              Text("↻ㄅ" + " " + "i18n:KeyboardLayout.EtenTraditionalShort".i18n)
            }
          }
          UserDef.kKeyboardParser4Zhuyin.renderUI()
          UserDef.kAlphanumericalKeyboardLayout.renderUI()
        }
        Section(header: Text("i18n:Settings.SectionKeyboardShortcuts".i18n)) {
          VwrSettingsPaneKeyboard_KeyboardShortcuts()
        }
      }.formStyled()
        .frame(
          minWidth: CtlSettingsUI.formWidth,
          maxHeight: CtlSettingsUI.contentMaxHeight
        )
    }
  }

  // MARK: - VwrSettingsPaneKeyboard_KeyboardShortcuts

  @available(macOS 14, *)
  private struct VwrSettingsPaneKeyboard_KeyboardShortcuts: View {
    // MARK: - Main View

    var body: some View {
      HStack(alignment: .top, spacing: NSFont.systemFontSize) {
        VStack(alignment: .leading) {
          UserDef.kUsingHotKeyAssociates.renderUI()
          UserDef.kUsingHotKeyCNS.renderUI()
          UserDef.kUsingHotKeyKanjiConversionMode.renderUI()
          UserDef.kUsingHotKeyRevLookup.renderUI()
        }
        Divider()
        VStack(alignment: .leading) {
          UserDef.kUsingHotKeyHalfWidthPunctuation.renderUI()
          UserDef.kUsingHotKeyCurrencyNumerals.renderUI()
          UserDef.kUsingHotKeyInputMode.renderUI()
        }
      }
    }
  }

  // MARK: - VwrSettingsPaneKeyboard_Previews

  @available(macOS 14, *)
  struct VwrSettingsPaneKeyboard_Previews: PreviewProvider {
    static var previews: some View {
      VwrSettingsPaneKeyboard()
    }
  }
