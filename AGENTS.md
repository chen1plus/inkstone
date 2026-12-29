# AGENTS.md

This handbook briefs AI coding assistants on the Inkstone (墨硯) macOS repository. Use only English or zh-Hant-TW for docs/comments/reviews; zh-Hans is allowed only in filename stems ending with -CHS, and there the required style is **zh-Hans-TW** — simplify the characters only and keep Taiwan vocabulary.

## 1. Project Snapshot

- **Purpose**: Native Zhuyin / Bopomofo input method for macOS using the standard Dachen keyboard layout, with simplified ↔ traditional isolation and a sandboxed distribution installer.
- **Implementation**: Pure Swift modules layered on AppKit/IMK. C(++)/ObjC(++) bridges exist only where Swift cannot interface directly with existing assets.
- **Primary packages**:
  - `Inkstone_MainAssembly4Darwin`: IMK front-end (Darwin surface `InputSession_DarwinSurface`, session-controller bindings, `SessionHost` wiring, UI bridges, sandbox glue).
  - `Inkstone_OSNeutral_LibVanguard`: Typing FSM, session core protocol (`SessionCoreProtocol`), Tekkon integration, user preference wiring.
  - `Inkstone_Homa`（模組 `Homa`）: DAG-DP assembler (sentence assembler) with candidate override, consolidation, revolver, and perception hooks — a *target* of the `Inkstone_OSNeutral_LibVanguard` package since the 2026-09-13 merge.
  - `Inkstone_Tekkon`（模組 `Tekkon`）: Dachen keyboard parser, Zhuyin/Bopomofo composer, phonabet utilities — likewise a target of `Inkstone_OSNeutral_LibVanguard`.
  - `Inkstone_LexiconAssembly`（模組 `LexiconAssembly`）: LM instantiation facade, user phrase memory, perception override, associated phrases — likewise a target of `Inkstone_OSNeutral_LibVanguard`.
  - **That package also holds the whole typing closure**: since 2026-09-13 it carries the former `Inkstone_Shared`、`Inkstone_LexiconAssembly`、`Inkstone_Homa`、`Inkstone_Tekkon`、`Inkstone_BPMFVS`、`Inkstone_BrailleSputnik` packages as same-named targets, shipping as **one** dynamic library. Module names are unchanged, so `import Shared` / `import Tekkon` / … still work; only the package that vends them changed.
  - `Packages/Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension/`（模組 `SwiftExtension`）: general-purpose Swift/Foundation utilities. It sits **inside** the aggregate directory as a nested subpackage (SwiftPM accepts nested packages), which keeps the `.package(path:)` string identical in this repo and `vChewing-LibVanguard` — that is what lets the two manifests stay byte-identical. It was folded into the aggregate in the same 2026-09-13 merge, then extracted again to ship as its own dynamic product; see the *Dynamic products* note below. It ships as its own dynamic product — named `VanguardSwiftExtension` after its packaging role — while the module keeps its original name, so `import SwiftExtension` stays the spelling everywhere.
  - Packages that stay separate include `Inkstone_OSFrameworkImpl` (AppKit result-builder DSL), `Inkstone_SettingsUI`, and the rest of the Darwin-side surface.
- **Lexicon assets**: Compiled factory lexicons (`.txtMap`) and the two associated-phrase templates are produced **out of band** by `Lexicon/` (`make lexiconModern`): that stand-alone package runs the remote `VanguardTextMapPlugin` / `TextTemplateAssetInjectorPlugin` plugins of `vChewing-VanguardLexicon` **once, host-only**, and collects their output into `Lexicon/Build/`. `make lexiconModern` then runs `Scripts/strip-factory-kana.swift` on the factory `.txtMap`, removing pure-kana syllable entries (type 8 and the pure-kana type-9 `ごめんなさい`) while keeping mixed-script entries and kaomoji, and rewrites the header counts and key line map. The local `LexiconAssetRelayPlugin` in `Inkstone_MainAssembly4Darwin` then copies those files into that package's resource bundle — a byte copy, not a compile. `make lexiconModern` records the pinned lexicon version in a `.lexicon-stamp` inside `Lexicon/Build/`. Every `make` build entry point (`debug`, `debuggable`, `release`, `pkg`, `test`) depends on `lexiconModern`; a bare `swift build` or `swift test` without those assets stops at the relay plugin with an explicit message. The runtime backend is `VanguardTrie.TextMapTrie` (sorted-array key index with binary search, on-demand VALUES parsing, bounded parsed-entry cache).

## 2. Environment & Build Paths

- **Authoritative toolchain**: Swift 6.4+ (`Package.swift` declares `swift-tools-version` 6.4; CI runs on the `xcode-27` runner).
- **Runtime target**: macOS 12 Monterey and newer. Older macOS support lives in another repo.
- **Toolchain floor**: Xcode 27 ships Swift 6.4; Intel Macs top out at Xcode 26.x (< 6.4), so they must use a 6.4+ SwiftPM toolchain. The repository no longer ships an Xcode project: every build uses SwiftPM through the `Makefile` (or bare `swift build` for package-level work).
- **Build system**: Swift Package Manager (SwiftPM, `swift-tools-version` 6.4) via `Package.swift` root manifest. App bundle assembly and universal binary scripting via `Makefile` with `BundleApps` CommandPlugin.
- **CLI builds**:
  - Universal binary release: `make release` (builds arm64 + x86_64, creates the ad-hoc signed `Inkstone.app` in `Build/Products/Release/`).
  - PKG release: `make pkg` depends on `release` and runs `BuildPKG.sh` to produce `Build/Inkstone-macOS-<version>-unsigned.pkg`; `make pkg-signed` signs and notarizes it. `make install` builds `pkg` and opens the unsigned package in macOS Installer.
  - Debug native build: `make debug` (single-arch; `Inkstone.app` output under `Build/Products/Debug/`).
  - Developer diagnostics host: `make debuggable` (native-arch Debug build of the separate `Packages/DebugTarget` package, macOS 15.6+; creates `Build/Products/Debug/DebugTarget.app` with a release-optimized reranker helper). It is not part of `make release` or `make pkg`.
  - Package-only tests: `cd Packages/Inkstone_OSNeutral_LibVanguard && swift build && swift test`.
- **First-time setup**: `make update` (fetches/generates lexicons) then `make release`.
- **Dynamic products**: the typing closure ships as **one** dynamic library from `Packages/Inkstone_OSNeutral_LibVanguard` (`.library(name: "Vanguard", type: .dynamic, …)`, product file `libVanguard.dylib`; package named `LibVanguard`, aggregate target/module `LibVanguard` — that is the one the app-side packages `import`). The utility module `SwiftExtension` (shipped as the dynamic product `VanguardSwiftExtension`) is **deliberately not part of that closure**: it lives in its own nested package `Packages/Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension/` and ships as a *second* dynamic library (`libVanguardSwiftExtension.dylib`), which `Inkstone.app` links alongside the first. SwiftPM only links a product dynamically **across** package boundaries — a target belonging to a same-package dynamic product is still statically merged into same-package consumers, which would silently duplicate the module in one process. That duplicate is unacceptable here because `VanguardSwiftExtension` has types on `OSFrameworkImpl`'s public surface (`@ArrayBuilder` in a `public init`, plus a retroactive `DynamicProperty` conformance on `AppProperty`) and because `PrefMgr` carries ~103 `@AppProperty` properties inside the closure. On non-Darwin platforms that package's product is `.static`, so `libVanguard.dylib` embeds it there and no second library is produced. `Inkstone.app` is assembled through the shared `embedLinkedDylibs(of:into:availableDylibs:)`, which embeds **only the dylibs the executable actually links** (`otool -L` → `@rpath/*.dylib`) into `Contents/Frameworks/`, adds `@executable_path/../Frameworks` via `install_name_tool` before signing, and signs inner-out (dylib first, then the app) without `--deep`. Because ad-hoc signing leaves the process with no Team ID, the plugin injects `com.apple.security.cs.disable-library-validation` **only when frameworks are embedded**; the distribution path re-signs every nested binary with a real Team ID (`BuildPKG.sh`) and needs no such relaxation. Note that SwiftPM rejects any arrangement where a module is linked statically by both the app and the dynamic product (`duplication of library code`) — that is why the closure lives in a single package with a single dynamic product.

## 3. Repository Layout (quick map)

- `Packages/Inkstone_MainAssembly4Darwin/.../SessionController/`: IMK-facing Darwin surface. `InputSession_DarwinSurface.swift` holds the IMK entry surface (`init(controller:)`, `recognizedEvents`, `showPreferences`, `handleNSEvent(NSEvent)` conversion, IMKInputController surface, `toggleInputMode` TIS logic); `SessionControllerSputnik.swift` binds `IMKInputSessionController` to the session and forwards callbacks; `SessionHostWiring.swift` wires `SessionHost` closures (called from `MainSputnik4IME.init`).
- `Packages/Inkstone_MainAssembly4Darwin/.../LXManager/BundleAccessor.swift`: the custom `Bundle.currentSPM` accessor that locates factory lexicon resources.
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/LibVanguard/InputHandler/`: FSM split across triage, composition, candidate handling, and commissions; `InputHandler.swift` is the concrete handler class.
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/LibVanguard/Session/`: OS-independent session system — `SessionCoreProtocol` (shared session base protocol with `switchState()`/`resetInputHandler()` defaults), `SessionProtocol` + `InputSession` (the session class), `IMEState` factories / `IMEStateParsed`, `SessionHost` (host-injection point for all OS-dependent actions), `SessionClientProxy` (cross-platform client-proxy abstraction). Darwin-specific behavior lives in MainAssembly4Darwin via `SessionHost` wiring + the Darwin surface.
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/Homa/`: Assembler core (`Homa_Assembler.swift`, `Homa_PathFinder.swift`, candidate/consolidation APIs, etc.).
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/Tekkon/`: Dachen keyboard parser, composer, Zhuyin constants.
- `Packages/Inkstone_OSNeutral_LibVanguard/Sources/LexiconAssembly/`: LM instantiators, perception override, associated phrase derivation.
- `Packages/Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension/`: the general-purpose `SwiftExtension` utilities, kept as a **nested subpackage** inside the aggregate's own directory (SwiftPM accepts nested packages); placing it at `Deps/…` rather than as a sibling under `Packages/` makes `.package(path:)` resolve to the same relative path here and in `vChewing-LibVanguard`, which is what keeps the two manifests byte-identical. Package name and product name are `VanguardSwiftExtension`; the module/target name stays `SwiftExtension`, so call sites keep `import SwiftExtension`.
- `Packages/Inkstone_OSFrameworkImpl/`: AppKit result-builder DSL for SettingsCocoa window, etc.
- `Packages/Inkstone_SettingsUI/`: Preferences UI as a standalone package — SwiftUI `SettingsUI` for macOS 14+ (incl. the phrase editor and the About pane) plus the AppKit `SettingsCocoa` alternate; host actions are injected via `SettingsUIHost` closures (`SettingsUIHostWiring.swift` in MainAssembly).
- `Packages/PopupUI/`: Floating window UIs merged into one package (`PopupUI`) and vended together by the single `PopupUI` library product: `NotifierUI` notifications, `TooltipUI` / `StatusUI` tooltips, `PopupCompositionBuffer`, and the candidate window (`CandidateWindow` module plus its `TDK4AppKit` implementation; formerly the separate `Inkstone_CandidateWindow` package). Module names are unchanged, so `import NotifierUI` / `TooltipUI` / `PopupCompositionBuffer` / `CandidateWindow` stay the same.
- `Packages/DebugTarget/`: separate SwiftPM executable package (macOS 15.6+) for the developer-only `DebugTarget` diagnostics host: SettingsUI/SettingsCocoa memory profiling GUI plus `--cli`/`--mcp` engine harness, DOTF diagnostics, and JSON benchmark runner. Built only by `make debuggable` and packaged by `BundleApps`; not part of the shipping app. The bundle identifier, preference suite, `inkstonedbg://` URL scheme, and diagnostic log filenames keep their historical `InkstoneDebuggable` / `debuggable` spellings for continuity.
- `Plugins/BundleApps/`: CommandPlugin that assembles the `Inkstone.app` bundle (codesigning, entitlements, SPM bundle filtering).
- `Lexicon/`: a throwaway **host-only** SwiftPM package whose single target hosts the remote lexicon's two build-tool plugins *purely to trigger their build*. It produces `VanguardFactoryDict4Typing.txtMap`, `template-associatedPhrases-chs.txt`, and `template-associatedPhrases-cht.txt` into `Lexicon/Build/` (`make lexiconModern`), compiled once host-only instead of once per destination. It builds `--configuration release` (`LEXICON_CONFIG`, see §2), because the lexicon's data-build step is CPU-heavy and a debug plugin is markedly slower. 4.8.0 no longer produces a `.revlookup`; the plugin re-runs on every invocation (~35 s in debug; ~49 s when the whole release build is cold), having no inputs to compare against.
- `Makefile`: Root-level automation for universal binary builds (`swift build --arch arm64/x86_64`, `lipo` merge), lexicon toolchain integration, and CommandPlugin invocation.
- `BuildPKG.sh` + `ValueAdd/PKGInstallerAssets/`: stages the built `Inkstone.app` and pkg pre/post-install scripts, then uses `pkgbuild` / `productbuild` to assemble the macOS Installer `.pkg` (resources include welcome, license, conclusion, and background image).

## 4. Runtime Flow & Key Concepts

1. **Event capture**: IMK instantiates `IMKInputSessionController` (`Inkstone_IMKUtils`); `SessionControllerSputnik` forwards its NSEvents to the bound `InputSession`, which converts NSEvent→KBEvent (`InputSession_DarwinSurface.handleNSEvent`) and marshals them into `KBEvent` structures for the portable session core.
2. **FSM triage**: `InputHandler` in LibVanguard interprets events, orchestrates Tekkon composer, updates the Homa assembler, and switches `IMEState` instances.
3. **Composer**: Tekkon manages Zhuyin buffers, auto-correction, and exposes inline display strings.
4. **Assembler**: Homa Assembler builds DAG segments, snapshots perception intelligences, exposes candidate / consolidation / revolver APIs, and emits `assembledSentence` for UI rendering.
5. **Language Models**: `LXAssembly` merges factory lexicons (Vanguard TextMap format, served by `VanguardTrie.TextMapTrie` in the package-local `TrieKit` target), user phrases, exclusion lists, associated phrase suggestions, POM (perception / fading-memory) n-gram statistics, and perception override suggestions.
6. **UI update**: `InputSession` refreshes candidate window, composition buffer, tooltips, notifications, symbol menu.

Reference `Documents/algorithm.md` for the deep algorithm write-up (zh-Hant).

## 5. Development Guardrails

- **Language**: Code comments, docs, and commit messages in English or zh-Hant. (zh-Hans only in files if filenamestem ends with `-CHS` — and there the style is **zh-Hans-TW**: character-level simplification only, Taiwan vocabulary preserved. `支援` stays `支援`, never `支持`; `記憶體` → `记忆体`, never `内存`; `硬碟` → `硬碟`, never `硬盘`. Rewording a `-CHS` file's vocabulary into Mainland usage is drift, not a fix.)
- **UI**: AppKit by default — no Interface Builder nibs/storyboards, and AppKit windows are implemented with the AppKit Result Builder DSL (`Inkstone_OSFrameworkImpl`). Exception: the SwiftUI settings surface (`Inkstone_SettingsUI`, macOS 14+). On macOS below 14 the settings surface is `SettingsCocoa` (AppKit Result Builder DSL); on macOS 14+ it defaults to the SwiftUI `SettingsUI` (the Swift Observation macro it relies on requires macOS 14+), with `SettingsCocoa` kept as an AppKit alternate. Keep UI work on the main actor.
- **Preferences**: Extend `UserDef`, `PrefMgrProtocol`, and `PrefMgr` together. Avoid naked `UserDefaults.standard` access except in constrained scenarios.
- **User data paths**: Avoid hard-coded user data paths except where necessary in package test targets.
- **State machine**: Prefer new `IMEState` enum cases and explicit transition APIs over boolean shortcuts. `SessionCoreProtocol` (LibVanguard) provides `switchState()`/`resetInputHandler()` default implementations shared by mock tests and production; extend `InputHandlerProtocol` for per-event triage logic.
- **Conditional APIs**: Guard platform-specific code (`#if canImport(Darwin)`) as needed; keep Linux compatibility in `LibVanguard` package and its local dependencies.
- **Bundle resources**: SPM `#bundle` / `Bundle.module` is avoided in the `LibVanguard` closure — SwiftPM's generated accessor calls `fatalError` when the resource bundle is missing, which breaks dynamic-library loading and relocated builds. Use `ResourceLocator` (target of the same name in `Inkstone_OSNeutral_LibVanguard`) instead: it probes the host bundle, the anchor bundle, the sibling directory, and the loaded image's directory, and returns `nil` on failure. `Bundle.currentSPM` (MainAssembly4Darwin) is a nullable wrapper over it; it locates factory lexicons under `.app/Contents/Resources/` (not the `.app` root) to avoid codesign sandbox violations. Hosts may point the lookup at explicit locations via `ResourceProvision` (LibVanguard), `ResourceLocator.specifyResourceBundleURL(_:forBundleNamed:)`, or `BPMFVS.specifyDataURL(_:)`.
- **Re-exports**: Most Inkstone-specific packages declare dependencies through a dedicated `@_exported import XXX` file instead of inserting `import XXX` into every dependent file. Keep new code on that convention where one exists; it is what makes byte-identical mirroring with `vChewing-LibVanguard` practical.
- **ObjC(++)/C(++) style**: Follow Google Style Guide formatting for Objective-C(++) and C(++). There are no bridging headers; ObjC(++)/C(++) appears only in Swift Package dependency targets, for purposes not directly achievable in Swift.
- **Licensing**: Swift source files carry no per-file license banner; do not add one to new files. Licensing is expressed by the root `./LICENSE.txt` (Apache-2.0 with additional non-commercial terms, © Aaron Chen), with the vChewing-era MulanPSL-2.0 texts archived under `./Licenses/`. The `LibVanguard` dependency closure keeps its own LGPL v3.0 license files (and per-file LGPL headers) with the Swift static-linking exception, while `VanguardSwiftExtension` ships under its own MulanPSL-2.0 `LICENSE`; respect each module's own license and avoid mixing incompatible license assets.
- **Lexicon tooling**: Factory lexicons are compiled by the remote `VanguardTextMapPlugin` (Swift Package plugin from `vChewing-VanguardLexicon`) — but in a **separate, host-only** package, `Lexicon/`, so a universal build compiles them once instead of once per architecture. `make lexiconModern` produces them into `Lexicon/Build/`; the in-package `LexiconAssetRelayPlugin` copies them into `Inkstone_MainAssembly4Darwin`'s resource bundle. `make debug` / `debuggable` / `release` / `pkg` / `test` all depend on `lexiconModern`; a bare `swift build` or `swift test` on a tree without those assets fails with an explicit message telling you to run it. The runtime backend is `VanguardTrie.TextMapTrie` (sorted-array key index with binary search, on-demand VALUES parsing, bounded parsed-entry cache). Do not modify or commit generated lexicon assets; they are transient build artifacts.

## 6. Testing Expectations

- Unit tests live alongside each Swift package (`swift test`). Focus on deterministic cases that mirror reported issues.
- Tests run on the 6.4+ toolchain only (`swift test`).
- LibVanguard and MainAssembly packages host end-to-end style tests; consider snapshotting `PrefMgr` state before/after.
- Gate any new visual or debug output behind a preference flag so Release builds are unaffected.
- When touching Tekkon or Homa, craft stress tests covering multi-syllable input, perception overrides, cursor edge cases.
- Use `swift test --filter` to run targeted suites when debugging CI regressions.

## 7. Contribution Workflow

- **Commit format**: `ModuleName // SubModuleName: Change.` (Conventional Commit semantics kept terse.) Example: `LibVanguard // FSM: Fix cursor guard.`
- **Devlogs prose is zh-Hant-TW**: `vChewing-DevLogs` records are written in Traditional Chinese
  (Taiwan) -- `KnowledgeMemo4LLM.md` and its sub-articles (`KnowledgeMemo_SubArticles/`),
  `DevReqsHistory.md`, `Reqs4LLM/`, `Research/`. Do not narrate
  in Japanese, English, or Simplified Chinese. Exceptions: the owner's words quoted verbatim,
  i18n strings and terminology tables, and code/paths/API names. Replies to the owner are
  zh-Hant-TW too; the language they write in is not a cue to switch.
- **The English for 「零聲母」 is `null onset` (attributive `null-onset`); the identifier and the JSON
  key remain `nullOnset`.** The literal-zero renderings (zero onset · zero-onset · zero initials · zeroInitial) <!-- terminology-guard: allow -->
  are banned by the maintainer (P414). The pre-commit hook (`vChewing-DevLogs/Tools/check_integrity.py`)
  rejects any commit that carries one; a line that must quote one for the rule's own sake ends
  with `terminology-guard: allow`.
- **Reviews**: Highlight functional impact, state machine ramifications, and test coverage. Mention regression risk if tests are missing.
- **Devlogs entry point**: `vChewing-DevLogs/KnowledgeMemo4LLM.md` is an *index* now — when it is reachable, read it together with `KnowledgeMemo_SubArticles/00-RuleIndex.md`, then read in full the sub-articles the index routes your task to. Reading the index alone is not enough.
- **Dependencies**: Prefer SwiftPM-targeted adjustments. When external patches are unavoidable, document rationale in code comments and PR description.
- **Installer**: Keep pkg scripts idempotent. `pkgPreInstall.sh` / `pkgPostInstall.sh` must remain sandbox safe.
- **Documentation map**: This file is the canonical agent instruction source for the repo. For deep algorithm coverage (Tekkon, Homa, the language model, and the lexicon build process), read `Documents/algorithm.md` (zh-Hant); for historical rulings, follow the Devlogs entry point above.
- **Conflicting requests**: If a requested change conflicts with these guardrails, note the conflict in the PR description and propose an adjustment to the guardrail instead of silently violating it.

## 8. Quick Reference Checklist

- [ ] Honor language restrictions in new text.
- [ ] Update `.strings` when adding user-visible strings.
- [ ] Gate new APIs through protocols as needed.
- [ ] Run relevant `swift test` targets.
- [ ] Align new keyboard layouts with Tekkon parsers and symbol tables.

Questions from contributors should reference this file first; escalate only when guidance is missing or conflicting.
