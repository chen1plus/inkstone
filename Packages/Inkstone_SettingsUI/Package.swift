// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "SettingsUI",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "SettingsUI",
      targets: ["SettingsUI"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_OSNeutral_LibVanguard"),
    .package(path: "../Inkstone_Shared_DarwinImpl"),
    .package(path: "../Inkstone_OSFrameworkImpl"),
    .package(path: "../Inkstone_IMKUtils"),
    .package(path: "../Jad_BookmarkManager"),
  ],
  targets: [
    .target(
      name: "SettingsUI",
      dependencies: [
        .product(name: "Vanguard", package: "Inkstone_OSNeutral_LibVanguard"),
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
        .product(name: "OSFrameworkImpl", package: "Inkstone_OSFrameworkImpl"),
        .product(name: "IMKUtils", package: "Inkstone_IMKUtils"),
        .product(name: "BookmarkManager", package: "Jad_BookmarkManager"),
      ],
      resources: [.process("Resources")],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .testTarget(
      name: "SettingsUITests",
      dependencies: [
        "SettingsUI",
        .product(name: "Vanguard", package: "Inkstone_OSNeutral_LibVanguard"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
