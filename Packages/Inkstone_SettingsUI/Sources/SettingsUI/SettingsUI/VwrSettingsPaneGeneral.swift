// 本檔為 SwiftUI 專屬；

  import AppKit
  import SwiftUI

  // MARK: - VwrSettingsPaneGeneral

  @available(macOS 14, *)
  public struct VwrSettingsPaneGeneral: View {
    // MARK: Lifecycle

    public init() {
      _appleLanguageTag = .init(
        get: {
          let loadedValue = (
            UserDefaults.standard
              .array(forKey: UserDef.kAppleLanguages.rawValue) as? [String] ?? ["auto"]
          ).joined()
          let plistValueNotExist = (
            UserDefaults.standard
              .object(forKey: UserDef.kAppleLanguages.rawValue) == nil
          )
          let targetToCheck = (plistValueNotExist || loadedValue.isEmpty) ? "auto" : loadedValue
          return Shared.arrSupportedLocales
            .contains(targetToCheck) ? (plistValueNotExist ? "auto" : loadedValue) : "auto"
        }, set: { newValue in
          var newValue = newValue
          if newValue.isEmpty || newValue == "auto" {
            UserDefaults.standard.removeObject(forKey: UserDef.kAppleLanguages.rawValue)
          }
          if newValue == "auto" { newValue = "" }
          guard PrefMgr.shared.appleLanguages.joined() != newValue else { return }
          if !newValue.isEmpty { PrefMgr.shared.appleLanguages = [newValue] }
          vCLog(forced: true, "Inkstone App self-terminated due to UI language change.")
          NSApp.terminate(nil)
        }
      )
    }

    // MARK: Public

    // MARK: - Main View

    public var body: some View {
      Form {
        Section {
          VStack(alignment: .leading) {
            Text(
              "\u{2022} " + "i18n:InfoMessage.MouseWheelScrollWithCheatSheet".i18n
                + "\n\u{2022} " + "i18n:InfoMessage.DeleteKeyNote".i18n
            )
            .settingsDescription()
          }
        }

        // MARK: (header: Text("Interface Language:"))

        Section {
          UserDef.kAppleLanguages.bind($appleLanguageTag).render()
        }

        // MARK: (header: Text("Typing Settings:"))

        Section {
          UserDef.kReadingNarrationCoverage.renderUI {
            SpeechSputnik.shared.refreshStatus()
          }
          // 「敲字時自動糾正讀音組合」「允許對無效的讀音使用 BackSpace 編輯」「拼音並擊」
          // 「亦使用「\」或「¥」鍵啟用漢音鍵盤符號模式」
          // 此五項已遷往「行為設定」（Phase 248）。
          if Date.isTodayTheDate(from: 0_401) {
            UserDef.kShouldNotFartInLieuOfBeep.renderUI {
              onFartControlChange()
            }
          }
        }

        // MARK: (header: Text("Misc Settings:"))

        Section {
          HStack {
            UserDef.kCheckUpdateAutomatically.renderUI()
            Divider()
            UserDef.kIsDebugModeEnabled.renderUI()
          }
        }

      }.formStyled()
        .frame(
          minWidth: CtlSettingsUI.formWidth,
          maxHeight: CtlSettingsUI.contentMaxHeight
        )
        .alert(
          activeAlertTitle,
          isPresented: isShowingAlert
        ) {
          activeAlertButtons
        } message: {
          activeAlertMessage
        }
    }

    // MARK: Internal

    @Binding
    var appleLanguageTag: String

    // MARK: Private

    private enum ActiveAlert {
      case fartWarning
    }

    @State
    private var activeAlert: ActiveAlert?

    private var isShowingAlert: Binding<Bool> {
      .init(
        get: { activeAlert != nil },
        set: { if !$0 { activeAlert = nil } }
      )
    }

    private var activeAlertTitle: String {
      switch activeAlert {
      case .fartWarning: return "i18n:Common.Warning".i18n
      case .none: return ""
      }
    }

    private var activeAlertMessage: Text {
      switch activeAlert {
      case .fartWarning:
        return Text("i18n:UserDef.kShouldNotFartInLieuOfBeep.description".i18n)
      case .none:
        return Text(verbatim: "")
      }
    }

    @ViewBuilder
    private var activeAlertButtons: some View {
      switch activeAlert {
      case .fartWarning:
        Button("i18n:Common.Uncheck".i18n, role: .destructive) {
          PrefMgr.shared.shouldNotFartInLieuOfBeep = false
          IMEApp.buzz()
        }
        Button("i18n:Common.LeaveItChecked".i18n, role: .cancel) {
          PrefMgr.shared.shouldNotFartInLieuOfBeep = true
          IMEApp.buzz()
        }
      case .none:
        EmptyView()
      }
    }

    private func onFartControlChange() {
      if !PrefMgr.shared.shouldNotFartInLieuOfBeep {
        PrefMgr.shared.shouldNotFartInLieuOfBeep = true
        activeAlert = .fartWarning
        return
      }
      IMEApp.buzz()
    }
  }

  // MARK: - VwrSettingsPaneGeneral_Previews

  @available(macOS 14, *)
  struct VwrSettingsPaneGeneral_Previews: PreviewProvider {
    static var previews: some View {
      VwrSettingsPaneGeneral()
    }
  }

