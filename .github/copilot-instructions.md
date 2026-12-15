# GitHub Copilot Instructions

## Documentation Structure

This file provides GitHub Copilot-specific coding instructions. For comprehensive project documentation:

- **AGENTS.md**: Master documentation for all AI coding services (architecture, workflows, build pipelines, etc.)
- **algorithm.md**: Technical algorithm documentation (zh-Hant-TW)

**Note:** GitHub Copilot does not automatically read AGENTS.md files. Essential guidelines are included below.

---

## General Guidelines

- **Language restriction:** Use only English or zh-Hant-TW in all documentation, comments, and reviews. An exception is that `zh-Hans` is allowed in any file name stem ended with `-CHS`, where the required style is **zh-Hans-TW**: simplify the characters only and keep Taiwan vocabulary (e.g. `支援` stays `支援`, never `支持`). Other exceptions may be given by the developer.

## Project Context
- Input method for macOS built with AppKit/IMKit in Swift, backed by statistic-based language models loaded into `./Packages/Inkstone_OSNeutral_LibVanguard/Sources/LexiconAssembly` module.
- The current mainline sentence assembler is `./Packages/Inkstone_OSNeutral_LibVanguard/Sources/Homa`, which replaced the old Megrez runtime path during a big surgery in late April 2026 while keeping the same DAG-DP design direction.
- If you are on Linux or Windows NT, your only workspace is `./Packages/Inkstone_OSNeutral_LibVanguard` and its dependencies situated in `./Packages`. If you are on Windows, you can also work with `./Packages/Inkstone_MainAssembly4Darwin` and its dependencies situated in `./Packages` folder. Note that the session system (`InputSession`, `SessionProtocol`, `SessionHost`, etc.) now lives in `Inkstone_OSNeutral_LibVanguard` — session-involving development is possible on Linux/Windows, with all OS-dependent actions injected via `SessionHost` closures.
- Lexicon assets are compiled out of band by the stand-alone `LexiconZone/LexiconBuildTrigger` package (`make lexiconModern`, host-only, once per build cycle) via the remote `VanguardTextMapPlugin` / `TextTemplateAssetInjectorPlugin` plugins from `vChewing-VanguardLexicon`, collected into `LexiconZone/Build/`, and copied into `Inkstone_MainAssembly4Darwin`'s resource bundle by the local `LexiconAssetRelayPlugin`. `make` targets front `lexiconModern`; the Xcode schemes run `Scripts/ensure-lexicon-assets.sh` as a BuildAction pre-action, which compares the stamp in `LexiconZone/Build/` with the pinned version and rebuilds only when they differ.
- Tests are written among local Swift Packages situated in `./Packages/` folder. Tests are usually implemented on a case-by-case basis when an issue case comes out: Write a new test case to confirm the bug exists. 
- Do not add per-file license banners to new Swift source files; licensing is expressed by the root `./LICENSE.txt` (and each module's own `LICENSE` where present), except certain local Swift Packages whose files carry their own module license header.

## OS Framework Guidelines
- All AppKit windows are supposed to be constructed using AppKit Result Builder DSL. You can find its definitions in `./Packages/Inkstone_OSFrameworkImpl/`.
- Study the `UserDef` enum which manages raw UserDefaults keys with their data types and localization keys (used in the SettingsUI and SettingsCocoa window). If you extended `UserDef`, please also extend `PrefMgrProtocol` and `PrefMgr`. Direct access to UserDefaults are discouraged in most times unless really necessary.
- Localize UI strings with `NSLocalizedString("…", comment: "")` and update the localization assets (`.strings`) files. Note that `xcstring` assets can also be considered in the future if it is compatible with targets compiled for macOS 12.
- Follow the established flow: the portable `InputSession` (in `Inkstone_OSNeutral_LibVanguard`) is bound by `SessionControllerSputnik.swift` to IMK's `IMKInputSessionController` from `Inkstone_IMKUtils`; `InputSession_DarwinSurface.swift` converts NSEvents to KBEvents and forwards them to the session core; the session handles KeyUp events and lets `InputHandler` triage KeyDown events (as KBEvent); `IMEState` models state transitions.
- Do not dispatch the UI-related things to an async thread unless it is on the main actor.

## FSM Design
- Convert incoming NSEvents to KBEvents and let them triaged by `InputHandler`. This allows state transitions happen pass places and UI response flow with state changes.
- In most cases you don't need to extend the state machine. If you really have to, you can extend the state machine by adding new `IMEState` type enum cases plus explicit state transition APIs; bypass the existing states using booleans is discouraged, and you only use it whenever really necessary.

## Objective-C(++) & C(++) Guidelines
- There are no bridging headers for Xcode. However, some Objective-C(++) & C(++) contents are used in some Swift Package dependency targets for purposes not-directly-achievable in Swift.
- Always use Google Format of Style for Objective-C(++) & C(++).

## Tests and Tooling
- GitHub Coding Agent can only access Linux devenv in most times. `./Packages/Inkstone_OSNeutral_LibVanguard/` is the Linux-compilable target that the developer usually ask GitHub Coding Agent to work on. This package and `./Packages/Inkstone_OSNeutral_LibVanguard/Sources/Homa/` are the primary places to add migration-related tests.
- Factory lexicons come from the separate `vChewing-VanguardLexicon` repository in Vanguard TextMap format (`.txtMap`), produced once by `LexiconZone/LexiconBuildTrigger` (`make lexiconModern`) and copied into `Inkstone_MainAssembly4Darwin` by the local `LexiconAssetRelayPlugin` (no git submodule). Run `make lexiconModern` (or any of `make debug` / `release` / `archive`, which depend on it) before a bare `swift build` / `swift test` / Xcode build, otherwise the relay plugin fails with an explicit message. The former `CSQLite3` dependency has been fully removed from this repository; Yahoo KeyKey data import in `Inkstone_OtherIMEDataReader` now uses the system libsqlite3. Regenerate lexicon assets via `make update` when explicitly instructed.

## Git Commit Convention

- Use Conventional Commits format for all commits and pull requests.
- Format: `ModuleName // SubModuleName: Changes-described.`
- Example: `LibVanguard // Patch the codepoint converter for Linux.`
- Keep descriptions concise.
- Reference: https://www.conventionalcommits.org/

## Build System & CLI

- **Primary**: `make release` (universal arm64 + x86_64 with App Sandbox entitlements, hardened runtime, codesigned).
- **Alternative**: `make archive` (same but also creates `.xcarchive` with dSYMs for distribution).
- **Debug**: `make debug` (single native architecture, faster iteration).
- **Internals**: Makefile orchestrates per-arch Swift builds, lipo merge, lexicon assembly, and invokes `BundleApps` CommandPlugin for app bundle creation and signing.
- **Xcode cannot resolve Swift packages with an externally installed (OpenSource) toolchain**: resolution always runs on the toolchain Xcode itself ships, with no setting to delegate it. Since the manifest declares `swift-tools-version: 6.4` and Intel Macs top out at Xcode 26.x (< 6.4), **Xcode is no longer a usable build entry point on Intel Macs** — build through the SwiftPM CLI (`make spmDebug` / `make release`) against a 6.4+ toolchain instead. Apple silicon is unaffected: Xcode 27 ships Swift 6.4.
- **Resource lookup**: `MainAssembly4Darwin` uses custom `Bundle.currentSPM` accessor (`BundleAccessor.swift`) to locate factory lexicons from `.app/Contents/Resources/` (not `.app/` root) to avoid codesign sandbox violations.

## Things to Beware / Avoid
- When implementing new APIs for InputSession and InputHandler, please put them onto the protocols if possible. For shared session-management logic (state transitions, handler reset), prefer `SessionCoreProtocol` (defined in LibVanguard, `Session/SessionCoreProtocol.swift`) which provides default implementations of `switchState()` and `resetInputHandler()` shared between mock tests and production code. The session system is OS-independent: `InputSession`/`SessionProtocol` and the IMEState factories live in `Inkstone_OSNeutral_LibVanguard`'s `Session/` subdirectory; all OS-dependent actions (LXMgr, IMEApp, Notifier, AppDelegate, NS*, IMKHelper, etc.) are injected via `SessionHost` closures (see `SessionHost.swift` + `MainAssembly4Darwin/SessionHostWiring.swift`), with a Darwin surface (`InputSession_DarwinSurface.swift`) holding the IMK-facing entry points.
- Gate new APIs with availability checks (e.g. conditional compilation via `canImport(Darwin)` and Swift `@available` annotations) so shared packages keep compiling on Linux.
- This repo has no dependency of InterfaceBuilder assets. AppKit is used by default with self-crafted result builder DSLs to make the coding experience similar to SwiftUI. SwiftUI is used for the installer app (`./Packages/Inkstone_InstallerAssembly4Darwin/`) and the macOS 14+ settings surface `SettingsUI` in `./Packages/Inkstone_SettingsUI/` (which also hosts the phrase editor and the About pane); everything else stays AppKit. On macOS 12 Monterey and macOS 13 Ventura (i.e. below macOS 14), this repo uses SettingsCocoa (AppKit Result Builder DSL); on macOS 14 Sonoma and later it defaults to the SwiftUI SettingsUI (the Swift Observation macro it relies on requires macOS 14+), with SettingsCocoa kept as an AppKit alternate.
- User data is not expected to be referred from hard-coded path, unless it is necessary in Test targets of a Swift package.
- This repository uses Swift Testing / XCTest for unit tests among Swift packages situated in `./Packages` folder. Tests run on the 6.4+ side only.
- Do not manually edit or commit generated lexicon assets; they are transient build artifacts produced by the stand-alone `LexiconZone/LexiconBuildTrigger` package (`make lexiconModern`) into `LexiconZone/Build/`.
- The platforms in Swift package manifest file is ignored on non-Darwin platforms. Swift FOSS Foundation APIs on Darwin can be unavailable on earlier macOS releases due to Apple's deliberate intention of never backporting new Foundation APIs. Your removal of platforms can make some of those components not able to be compiled against macOS releases earlier than macOS 11. The caution above applies to the 6.4+ shipping manifest (`.macOS(.v12)`) only.
- Most Inkstone-specific packages prefer to use a dedicated file to handle `@_exported import XXX` dependency definitions to avoid insertion of `import XXX` to all files having codes dependent to `XXX`. This makes code-mirroring tasks between this repo and `vChewing-LibVanguard` (which stay byte-identical) much easier. Try not to break this convention if possible.
- Always confirm the current type of shell you are using (e.g., `powershell` or `zsh` or `bash`) before executing shell commands / writing shell scripts.
- If your current environment is macOS, please hesitate your use of python3 scripts unless being specifically told. Instead, prioritize powershell scripts or csharp scripts while running on macOS. If both powershell and csharp scripts are not available, you can use Swift scripts as the last resort. If Swift can't do it, use `python3` in lieu of `python`.

## Reference Files and Folders
- `./Packages/Inkstone_MainAssembly4Darwin/Sources/MainAssembly4Darwin/SessionController/`: `InputSession_DarwinSurface.swift` hosts the IMK-facing surface (controller binding, NSEvent→KBEvent conversion, `recognizedEvents`/`showPreferences`/IMKInputController surface, `toggleInputMode` TIS logic); `SessionControllerSputnik.swift` binds it to IMK's `IMKInputSessionController` (from `Inkstone_IMKUtils`), working with candidate window, IME settings, etc.; `SessionHostWiring.swift` injects `SessionHost` closures.
- `./Packages/Inkstone_OSNeutral_LibVanguard/`: The typing module `InputHandler` protocol working with the IMEStateProtocol-based finite state machine. Also hosts the OS-independent session system in the `Session/` subdirectory: `SessionCoreProtocol` (shared session state-transition logic `switchState()`/`resetInputHandler()` with default implementations), `SessionProtocol` + `InputSession` (the session class), `IMEState` factories / `IMEStateParsed`, `SessionClientProxy` (cross-platform client-proxy abstraction), and `SessionHost` (host-injection point for all OS-dependent actions).
- `./Packages/Inkstone_OSNeutral_LibVanguard/Sources/LexiconAssembly/`: Language model assembly (factory lexicon, user phrases, perceptor (LX_Perceptor), associated phrases).
- `./Packages/Inkstone_OSNeutral_LibVanguard/Sources/Homa/`: The current sentence assembler used by LibVanguard and MainAssembly.
- `./Packages/Inkstone_OSNeutral_LibVanguard/Sources/Tekkon/`: The phonabet composer designed for Chinese Phonabet (Zhuyin, Bopomofo) pronunciation data.
- `./Packages/Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension/`: the general-purpose `SwiftExtension` utilities, kept as a **nested subpackage** inside the aggregate's directory (SwiftPM accepts nested packages) so that `.package(path:)` resolves identically here and in the `vChewing-LibVanguard` repository and the two manifests stay byte-identical. Package and product name `VanguardSwiftExtension`; module/target name `SwiftExtension`.
- `./Packages/Inkstone_MainAssembly4Darwin/`: The sole module imported to the Xcode project. It integrates everything together. Real-simulation of typing experiences are handled in the unit tests of this package.
- `./Packages/Inkstone_SettingsUI/`: Standalone preferences package — SwiftUI `SettingsUI` (macOS 14+) and AppKit `SettingsCocoa`, incl. the phrase editor UI; host actions are injected via `SettingsUIHost` closures (see `MainAssembly4Darwin/SettingsUIHostWiring.swift`).
