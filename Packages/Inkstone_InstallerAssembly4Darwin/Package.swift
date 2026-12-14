// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "InstallerAssembly4Darwin",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "InstallerAssembly4Darwin",
      targets: ["InstallerAssembly4Darwin"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_IMKUtils"),
    .package(path: "../Inkstone_OSFrameworkImpl"),
    .package(path: "../Inkstone_Shared_DarwinImpl"),
    .package(path: "../Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension"),
  ],
  targets: [
    .target(
      name: "InstallerAssembly4Darwin",
      dependencies: [
        .product(name: "IMKUtils", package: "Inkstone_IMKUtils"),
        .product(name: "VanguardSwiftExtension", package: "VanguardSwiftExtension"),
        .product(name: "OSFrameworkImpl", package: "Inkstone_OSFrameworkImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .testTarget(
      name: "InstallerAssembly4DarwinTests",
      dependencies: ["InstallerAssembly4Darwin"],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
