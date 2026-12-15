# CLAUDE.md

Guidance for Claude-family coding agents working on the Inkstone (墨硯) macOS repository. Treat `AGENTS.md` as canonical for architecture and workflow; align with `.github/copilot-instructions.md` for shared guardrails. Use only English or zh-Hant-TW in documentation/comments/reviews; zh-Hans is allowed only in filename stems ending with -CHS, and there the required style is **zh-Hans-TW** — characters simplified, Taiwan vocabulary kept.

## Quick Checklist

- **Language**：Documentation、comments、reviews 僅能使用 English 或 zh-Hant-TW（檔名結尾 `-CHS` 可用 zh-Hans，且該處一律為 **zh-Hans-TW**：僅做字元簡化、詞彙沿用台灣用語——「支援」不寫成「支持」、「記憶體」寫成「记忆体」而非「内存」、「硬碟」不寫成「硬盘」。把 `-CHS` 檔的用詞改成大陸用法是漂移、不是修好）。尤其注意中文資訊電子術語必須得是 zh-Hant-TW。
- **Commits**：遵循 `ModuleName // SubModuleName: Change.` 的 Conventional Commit 風格。
- **Scope**：主要工作區位於 `Packages/`。Linux 環境僅構建 `Inkstone_OSNeutral_LibVanguard` 與其依賴。macOS 構建使用 `Package.swift` + `Makefile` + `BundleApps` CommandPlugin，權威工具鏈為 Swift 6.4+、runtime 目標為 macOS 12+（Swift 6.2／6.3 由封堵檔擋下）。另：Xcode 無法用另裝的 OpenSource toolchain 解讀 Swift Package，故 Intel Mac（Xcode 上限 26.x、內建 Swift < 6.4）已不能以 Xcode 建置本倉，須走 SwiftPM CLI ＋ 6.4+ toolchain；Apple silicon 不受影響。細節見 `AGENTS.md` §2。
- **UI 規範**：視窗預設以 AppKit 實作——使用 `Inkstone_OSFrameworkImpl` 的 AppKit Result Builder DSL、不得引入 Interface Builder 資產；例外為 `Inkstone_SettingsUI` 的 macOS 14+ SwiftUI 設定介面（含 PhraseEditor 語彙編輯器與 About 窗格）與 `Inkstone_InstallerAssembly4Darwin` 安裝程式的 SwiftUI。
- **FSM 流程**：維持 `InputSession → InputHandler (→ Homa) → IMEState` 流程；新增 API 時先更新協定（`SessionCoreProtocol` 提供共用的 `switchState()`/`resetInputHandler()` 預設實作；`InputHandlerProtocol` 處理輸入事件分診）。Sessions 體系已遷移至 LibVanguard 且 OS-independent——所有 OS-dependent 動作（LXMgr、IMEApp、Notifier、AppDelegate、NS*、IMKHelper 等）一律經 `SessionHost` 閉包注入（見 `SessionHostWiring.swift`），不要在 portable 會話程式碼內直接呼叫 Darwin 專屬 API。
- **Lexicon**：原廠辭典（`.txtMap`）與兩份使用者片語範本改由**帶外套件** `LexiconZone/LexiconBuildTrigger`（`make lexiconModern`，host-only 只建一次）以遠端 `VanguardTextMapPlugin` / `TextTemplateAssetInjectorPlugin`（`vChewing-VanguardLexicon`）產製、集中到 `LexiconZone/Build/`，再由 `Inkstone_MainAssembly4Darwin` 內的本地 `LexiconAssetRelayPlugin` 純複製注入資源 bundle。之所以搬出來：那兩支 plugin 的 build command 無 `inputFiles`，SwiftPM 對每個 destination 各跑一次，`make release` 的 arm64／x86_64 便各編一次辭典（實測各 35–49 秒）。`make debug`／`release`／`archive`／`test` 均已前置 `lexiconModern`；Xcode 側由三個 `.xcscheme` 的 BuildAction pre-action 跑 `Scripts/ensure-lexicon-assets.sh`（比對 `LexiconZone/Build/.lexicon-stamp` 與 manifest 之 pin，對得上即 no-op——**刻意不用 build phase**：需要資產的是套件目標本身，app target 的 phase 排在其依賴之後，救不了冷啟）；裸跑 `swift build`／`swift test` 不經 scheme，資產缺席時 relay plugin 仍明確報錯並指出該跑的命令。該 pre-action 的 `scriptText` **一律 ASCII**：Xcode 存檔時會重寫 scheme、把非 ASCII 字元改寫成數值字元參照，留一個中文字就會讓之後每次存檔都多出無謂的 diff。編譯後的成品為暫時構建產物，不應簽入版控。
- **ObjC(++)/C(++) 風格**：Objective-C(++) 與 C(++) 原始碼請遵守 Google Style Guide 的格式規範。
- **使用者資料路徑**：除非是 Swift Package 的測試目標所需，請勿在程式中寫死使用者資料路徑。

## Entry Points

- `Packages/Inkstone_MainAssembly4Darwin/.../SessionController/InputSession_DarwinSurface.swift`：IMK 進入表面（`InputSession` 的 Darwin 端：controller 綁定、NSEvent→KBEvent 轉換、IMKInputController surface、`toggleInputMode` TIS 邏輯）；`SessionHostWiring.swift` 注入 `SessionHost` 閉包。
- `Packages/Inkstone_MainAssembly4Darwin/.../LXManager/BundleAccessor.swift`：自訂 `Bundle.currentSPM` 查詢器，用於定位 factory 詞庫資源。
- `Packages/Inkstone_SettingsUI/`：偏好設定獨立套件——SwiftUI `SettingsUI`（macOS 14+，含 PhraseEditor 語彙編輯器與 About 窗格）與 AppKit `SettingsCocoa` 並存；主程式端以 `SettingsUIHostWiring.swift`（`SettingsUIHost` 閉包注入）接線。
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/LibVanguard/InputHandler/`：FSM 實作、Tekkon/Homa 橋接。
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/LibVanguard/Session/`：OS-independent 會話體系——`SessionCoreProtocol`（共用基底協定，提供 `switchState()`/`resetInputHandler()` 預設實作）、`SessionProtocol`＋`InputSession`（會話類別）、`IMEState` factories／`IMEStateParsed`、`SessionClientProxy`（跨平台客戶端 proxy 抽象）、`SessionHost`（OS-dependent 動作注入點）。Darwin 專屬行為由 MainAssembly 的 `SessionHostWiring` 注入＋Darwin surface 提供。
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/Tekkon/`：注音/拼音解析、組筆處理。
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/Homa/`：DAG-DP 組字器、候選輪替／鞏固 API、POM 觀測資料生成器。
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/LexiconAssembly/`：語言模型匯流、使用者詞語、關聯詞、POM 記憶管理。
- `Packages/Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension/`：通用 `SwiftExtension` 工具套件，以**巢狀子套件**形式置於聚合體目錄內（SwiftPM 接受巢狀套件）；如此兩倉 `.package(path:)` 同字串、manifest 得以逐位元組相同。package 名與產品名為 `VanguardSwiftExtension`、target／模組名為 `SwiftExtension`（全倉一律 `import SwiftExtension`）。

## Testing & Tooling

- 針對變更的 package 執行 `swift test`；對 Tekkon/Homa 相關改動請補齊邊界案例。
- 測試一律在 Swift 6.4+ 側以 `swift test` 執行。
- 偏好 (PrefMgr) 相關測試需在測試前後還原設定，避免滲漏。
- 若新增可視化或除錯輸出，透過偏好旗標控制，避免影響 Release 組建。

## Docs to Read First

- `AGENTS.md`：完整開發守則。
- `algorithm.md`：Tekkon、Homa、語言模型、詞庫製程的詳細說明（zh-Hant）。
- `.github/copilot-instructions.md`：Copilot/Claude 共用的即時守則。

遵守以上規範能確保與維護者協作順暢。如遇到與守則衝突的新需求，請在 PR 說明內註記並提出調整建議。