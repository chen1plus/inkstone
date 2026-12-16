// swift-tools-version: 6.4
import PackageDescription

#if os(macOS)
  let package = Package(
    name: "InkstoneIME",
    platforms: [
      .macOS(.v12),
    ],
    products: [
      .executable(
        name: "Inkstone",
        targets: ["Inkstone"]
      ),
    ],
    dependencies: [
      .package(path: "./Packages/Inkstone_MainAssembly4Darwin"),
    ],
    targets: [
      // MARK: - Executable Targets

      .executableTarget(
        name: "Inkstone",
        dependencies: [
          .product(name: "MainAssembly4Darwin", package: "Inkstone_MainAssembly4Darwin"),
        ],
        path: "./Sources/InkstoneIME_macOS",
        exclude: ["Resources"],
        sources: ["Modules"],
        swiftSettings: [
          .defaultIsolation(MainActor.self),
        ]
      ),
      // MARK: - Build Plugin

      /// Assembles the macOS `.app` bundle for Inkstone.
      ///
      /// Usage:
      /// ```
      /// swift package --allow-writing-to-package-directory bundle-apps
      /// swift package --allow-writing-to-package-directory bundle-apps -- --debug
      /// ```
      ///
      /// Output goes to `Build/Products/Release/` (or `Debug/`).
      .plugin(
        name: "BundleApps",
        capability: .command(
          intent: .custom(
            verb: "bundle-apps",
            description: "Build and assemble the macOS app bundle for Inkstone"
          ),
          permissions: [
            .writeToPackageDirectory(
              reason: "Creates app bundles in Build/Products/"
            ),
          ]
        )
      ),
    ]
  )

#else

  let package = Package(
    name: "InkstoneIME",
    targets: []
  )

#endif
