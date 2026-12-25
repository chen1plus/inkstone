// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "NotifierUI",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "NotifierUI",
      targets: ["NotifierUI", "TooltipUI", "PopupCompositionBuffer"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_Shared_DarwinImpl"),
  ],
  targets: [
    .target(
      name: "NotifierUI",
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
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
    .target(
      name: "PopupCompositionBuffer",
      dependencies: [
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
        .product(name: "Shared_DarwinImpl", package: "Inkstone_Shared_DarwinImpl"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
