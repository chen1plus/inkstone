// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "Shared_DarwinImpl",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "Shared_DarwinImpl",
      targets: ["Shared_DarwinImpl"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_OSFrameworkImpl"),
    .package(path: "../Inkstone_OSNeutral_LibVanguard"),
    .package(path: "../Inkstone_OSNeutral_LibVanguard/Deps/VanguardSwiftExtension"),
    .package(path: "../Inkstone_IMKUtils"),
  ],
  targets: [
    .target(
      name: "Shared_DarwinImpl",
      dependencies: [
        .product(name: "OSFrameworkImpl", package: "Inkstone_OSFrameworkImpl"),
        .product(name: "Vanguard", package: "Inkstone_OSNeutral_LibVanguard"),
        .product(name: "IMKUtils", package: "Inkstone_IMKUtils"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .testTarget(
      name: "Shared_DarwinImplTests",
      dependencies: [
        "Shared_DarwinImpl",
        .product(name: "OSFrameworkImpl", package: "Inkstone_OSFrameworkImpl"),
        .product(name: "Vanguard", package: "Inkstone_OSNeutral_LibVanguard"),
        .product(name: "IMKUtils", package: "Inkstone_IMKUtils"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
