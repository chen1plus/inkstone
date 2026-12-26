// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "InkstoneDebuggable",
  platforms: [
    .macOS("15.6"),
  ],
  products: [
    .executable(
      name: "InkstoneDebuggable",
      targets: ["InkstoneDebuggable"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_MainAssembly4Darwin"),
  ],
  targets: [
    .executableTarget(
      name: "InkstoneDebuggable",
      dependencies: [
        .product(name: "MainAssembly4Darwin", package: "Inkstone_MainAssembly4Darwin"),
      ],
      path: "Sources/InkstoneDebuggable",
      exclude: ["Resources", "RunStackLogRound.sh"],
      swiftSettings: [
        .defaultIsolation(MainActor.self),
      ]
    ),
  ]
)
