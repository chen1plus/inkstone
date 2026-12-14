// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "MainAssembly4Darwin",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "MainAssembly4Darwin",
      targets: ["MainAssembly4Darwin"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_FolderMonitor"),
    .package(path: "../HangarRash_SwiftyCapsLockToggler"),
    .package(path: "../Jad_BookmarkManager"),
    .package(path: "../Inkstone_ModifierKeyHitChecker"),
    .package(path: "../Inkstone_CandidateWindow"),
    .package(path: "../Inkstone_Hotenka"),
    .package(path: "../Inkstone_IMKUtils"),
    .package(path: "../Inkstone_OtherIMEDataReader"),
    .package(path: "../Inkstone_NotifierUI"),
    .package(path: "../Inkstone_PopupCompositionBuffer"),
    .package(path: "../Inkstone_Shared_DarwinImpl"),
    .package(path: "../Inkstone_SettingsUI"),
    .package(path: "../Inkstone_OSNeutral_LibVanguard"),
    .package(path: "../Inkstone_TooltipUI"),
    .package(path: "../Inkstone_Uninstaller"),
    .package(path: "../Inkstone_UpdateSputnik"),
  ],
  targets: [
    // 語料庫資產的注入已改由本地 plugin 純複製完成（來源是 `LexiconZone/LexiconBuildTrigger` 之
    // 帶外產物）：遠端 lexicon 的兩支 buildTool plugin 每遇一個 destination 就重跑一次辭典編譯，
    // 令 `make release` 的兩個 slice 各建一次。詳見 `Plugins/LexiconAssetRelay/plugin.swift`。
    .plugin(
      name: "LexiconAssetRelayPlugin",
      capability: .buildTool(),
      path: "Plugins/LexiconAssetRelay"
    ),
    .target(
      name: "MainAssembly4Darwin",
      dependencies: [
        .product(name: "BookmarkManager", package: "Jad_BookmarkManager"),
        .product(name: "CandidateWindow", package: "Inkstone_CandidateWindow"),
        .product(name: "FolderMonitor", package: "Inkstone_FolderMonitor"),
        .product(name: "Hotenka", package: "Inkstone_Hotenka"),
        .product(name: "IMKUtils", package: "Inkstone_IMKUtils"),
        .product(name: "OtherIMEDataReader", package: "Inkstone_OtherIMEDataReader"),
        .product(name: "NotifierUI", package: "Inkstone_NotifierUI"),
        .product(name: "PopupCompositionBuffer", package: "Inkstone_PopupCompositionBuffer"),
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
        .product(name: "SettingsUI", package: "Inkstone_SettingsUI"),
        .product(name: "ModifierKeyHitChecker", package: "Inkstone_ModifierKeyHitChecker"),
        .product(name: "SwiftyCapsLockToggler", package: "HangarRash_SwiftyCapsLockToggler"),
        .product(name: "Vanguard", package: "Inkstone_OSNeutral_LibVanguard"),
        .product(name: "TooltipUI", package: "Inkstone_TooltipUI"),
        .product(name: "Uninstaller", package: "Inkstone_Uninstaller"),
        .product(name: "UpdateSputnik", package: "Inkstone_UpdateSputnik"),
      ],
      resources: [
        .process("Resources"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ],
      plugins: [
        .plugin(name: "LexiconAssetRelayPlugin"),
      ]
    ),
    .testTarget(
      name: "MainAssembly4DarwinTests",
      dependencies: [
        "MainAssembly4Darwin",
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
