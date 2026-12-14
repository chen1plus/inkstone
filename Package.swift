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
      .executable(
        name: "InkstoneInstaller",
        targets: ["InkstoneInstaller"]
      ),
    ],
    dependencies: [
      .package(path: "./Packages/Inkstone_InstallerAssembly4Darwin"),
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
      .executableTarget(
        name: "InkstoneInstaller",
        dependencies: [
          .product(name: "InstallerAssembly4Darwin", package: "Inkstone_InstallerAssembly4Darwin"),
        ],
        path: "./Sources/Installer_macOS",
        exclude: ["Resources"],
        swiftSettings: [
          .defaultIsolation(MainActor.self),
        ]
      ),

      // MARK: - Build Plugin

      /// Assembles macOS `.app` bundles for Inkstone and InkstoneInstaller.
      ///
      /// Usage:
      /// ```
      /// swift package --allow-writing-to-package-directory bundle-apps
      /// swift package --allow-writing-to-package-directory bundle-apps -- --debug
      /// swift package --allow-writing-to-package-directory bundle-apps -- --archive
      /// ```
      ///
      /// Output goes to `Build/Products/Release/` (or `Debug/`).
      /// With `--archive`, also creates an `.xcarchive` in
      /// `~/Library/Developer/Xcode/Archives/`.
      .plugin(
        name: "BundleApps",
        capability: .command(
          intent: .custom(
            verb: "bundle-apps",
            description: "Build and assemble macOS app bundles for Inkstone and InkstoneInstaller"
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
