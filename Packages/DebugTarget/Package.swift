// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "DebugTarget",
  platforms: [
    .macOS("15.6"),
  ],
  products: [
    .executable(
      name: "DebugTarget",
      targets: ["DebugTarget"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_MainAssembly4Darwin"),
  ],
  targets: [
    .executableTarget(
      name: "DebugTarget",
      dependencies: [
        .product(name: "MainAssembly4Darwin", package: "Inkstone_MainAssembly4Darwin"),
      ],
      path: "Sources/DebugTarget",
      exclude: ["Resources", "RunStackLogRound.sh"],
      swiftSettings: [
        .defaultIsolation(MainActor.self),
      ]
    ),
  ]
)
