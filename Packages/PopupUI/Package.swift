// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "PopupUI",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "PopupUI",
      targets: [
        "NotifierUI", "TooltipUI", "PopupCompositionBuffer", "CandidateWindow", "TDK4AppKit",
      ]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_Shared_DarwinImpl"),
  ],
  targets: [
    .target(
      name: "NotifierUI",
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .target(
      name: "PopupUICommon",
      dependencies: [
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .target(
      name: "TooltipUI",
      dependencies: [
        .target(name: "PopupUICommon"),
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .target(
      name: "PopupCompositionBuffer",
      dependencies: [
        .target(name: "PopupUICommon"),
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .target(
      name: "CandidateWindow",
      dependencies: [
        .target(name: "TDK4AppKit"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .target(
      name: "TDK4AppKit",
      dependencies: [
        .target(name: "PopupUICommon"),
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .testTarget(
      name: "NotifierUITests",
      dependencies: [
        .target(name: "NotifierUI"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .testTarget(
      name: "TDK4AppKitTests",
      dependencies: [
        .target(name: "TDK4AppKit"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
