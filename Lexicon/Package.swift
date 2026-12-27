// swift-tools-version: 6.4
import PackageDescription

// SwiftPM 對每個 destination（＝每個 `--arch`／每個 config）各跑一次 build command，故只要把
// plugin 掛在 app 自己的建置目標上，`make release` 的 arm64 與 x86_64 兩個 slice 就會各建一次
// 原廠辭典（實測各約 35–49 秒）。改由本套件統一建置，再由 `Inkstone_MainAssembly4Darwin` 純複製
// 注入，整條鏈就只建一次。
//
// 本套件不產出任何可執行檔或函式庫，`LexiconBuildTrigger` 這個空 enum 僅是 plugin 的附著點。
let package = Package(
  name: "LexiconBuildTrigger",
  platforms: [.macOS(.v12)],
  dependencies: [
    .package(url: "https://gitee.com/vChewing/vChewing-VanguardLexicon.git", exact: "5.2.5")
  ],
  targets: [
    .target(
      name: "LexiconBuildTrigger",
      plugins: [
        .plugin(name: "TextTemplateAssetInjectorPlugin", package: "vChewing-VanguardLexicon"),
        .plugin(name: "VanguardTextMapPlugin", package: "vChewing-VanguardLexicon"),
      ]
    )
  ]
)
