// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "Uninstaller",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "Uninstaller",
      targets: ["Uninstaller"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_OSFrameworkImpl"),
  ],
  targets: [
    .target(
      name: "Uninstaller",
      dependencies: [
        .product(name: "OSFrameworkImpl", package: "Inkstone_OSFrameworkImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
