// 本檔為 SwiftUI 專屬；

  import SwiftUI

  // MARK: - VwrSettingsPaneBehavior

  @available(macOS 14, *)
  public struct VwrSettingsPaneBehavior: View {
    // MARK: - Main View

    public var body: some View {
      Form {
        Section {
          UserDef.kSpecifiedNotifyUIColorScheme.renderUI()
          UserDef.kShowNotificationsWhenTogglingCapsLock.renderUI()
          UserDef.kShowNotificationsWhenTogglingShift.renderUI()
          UserDef.kAlwaysShowTooltipTextsHorizontally.renderUI()
            .disabled(Bundle.main.preferredLocalizations[0] == "en")
          UserDef.kShowModeDescriptionOnActivatingServer.renderUI()
          UserDef.kBeepSoundPreference.renderUI()
        }

        Section {
          UserDef.kMixedAlphanumericalEnabled.renderUI()
          // 該二子選項僅在中英混打模式啟用時才有作用；母選項關閉時，其在程式端已被合取吸收，
          // 故不另作 UI 層的「連動停用」（Cocoa 側亦同）。
          UserDef.kMixedAlnumJudgeReadingsBySequentialRawKeyOrder.renderUI()
          UserDef.kEnableLatchedAlnumStateInMixedAlnumMode.renderUI()
        }

        Section {
          UserDef.kSpaceKeyBehaviorAgainstICB.renderUI()
          UserDef.kPreferredRevolverForceLevel.renderUI()
          UserDef.kEscToCleanInputBuffer.renderUI()
          UserDef.kAlsoConfirmAssociatedCandidatesByEnter.renderUI()
          UserDef.kSpecifyShiftBackSpaceKeyBehavior.renderUI()
          UserDef.kSpecifyShiftTabKeyBehavior.renderUI()
            .pickerStyle(RadioGroupPickerStyle())
        }

        Section {
          UserDef.kSpecifyShiftSpaceKeyBehavior4EmptyState.renderUI()
          UserDef.kSpecifyShiftSpaceKeyBehavior4CandidateWindow.renderUI()
          UserDef.kUseSpaceToCommitHighlightedCandidate4SCPC.renderUI()
        }

        Section {
          UserDef.kSpecifyCmdOptCtrlEnterBehavior.renderUI()
          VStack(alignment: .leading) {
            UserDef.kReflectBPMFVSInCompositionBuffer.renderUI()
            if let urlBPMFVS = URL(string: "https://github.com/ButTaiwan/bpmfvs") {
              Link(destination: urlBPMFVS) {
                Text(verbatim: "→ BPMFVS @ GitHub")
                  .controlSize(.small)
                  .multilineTextAlignment(.leading)
                  .frame(maxWidth: .infinity, alignment: .leading)
                  .foregroundStyle(Color.accentColor)
              }
            }
          }
        }

        Section {
          UserDef.kUpperCaseLetterKeyBehavior.renderUI()
          UserDef.kNumPadCharInputBehavior.renderUI()
        }

        Section {
          UserDef.kSpecifyIntonationKeyBehavior.renderUI()
          UserDef.kSuppressTooltipForIntonationKeyOverrideEvents.renderUI()
          UserDef.kAcceptLeadingIntonations.renderUI()
        }

        Section {
          UserDef.kBypassNonAppleCapsLockHandling.renderUI()
          UserDef.kShareAlphanumericalModeStatusAcrossClients.renderUI()
          VStack(alignment: .leading) {
            UserDef.kTogglingAlphanumericalModeWithLShift.renderUI {
              SettingsUIHost.shared.resyncShiftKeyUpCheckerSettings()
            }
            UserDef.kTogglingAlphanumericalModeWithRShift.renderUI {
              SettingsUIHost.shared.resyncShiftKeyUpCheckerSettings()
            }
            Spacer()
            Group {
              Text(" ") +
                Text(String(format: "i18n:InfoMessage.FeatureRequiresMacOS:%@".i18n, "10.15"))
                + Text(CtlSettingsUI.sentenceSeparator)
                + Text("i18n:settings.shiftKeyASCIITogle.description".i18n)
            }.settingsDescription()
          }
          UserDef.kShiftToggleOffTogetherWithCapsLock.renderUI()
        }

        Section {
          UserDef.kAutoSwitchToASCIIModeForSpecifiedClients.renderUI()
          AutoASCIIModeClientsEditor()
        }

        Section {
          UserDef.kFuriousTypingEnabled4Zhuyin.renderUI()
        }

        // Phase 248：以下三段係自「一般設定」遷入者，各為獨立之 Section（事主明示）。

        Section {
          UserDef.kAutoCorrectReadingCombination.renderUI()
          UserDef.kKeepReadingUponCompositionError.renderUI()
        }

        Section {
          UserDef.kUseSCPCTypingMode.renderUI()
        }

        Section {
          UserDef.kClassicHaninKeyboardSymbolModeShortcutEnabled.renderUI()
        }
      }.formStyled()
        .frame(
          minWidth: CtlSettingsUI.formWidth,
          maxHeight: CtlSettingsUI.contentMaxHeight
        )
    }
  }

  // MARK: - VwrSettingsPaneBehavior_Previews

  @available(macOS 14, *)
  struct VwrSettingsPaneBehavior_Previews: PreviewProvider {
    static var previews: some View {
      VwrSettingsPaneBehavior()
    }
  }
