// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "ModifierKey",
  platforms: [
    .macOS(.v12),
  ],
  products: [
    .library(
      name: "ModifierKey",
      targets: ["ModifierKey"]
    ),
  ],
  dependencies: [
    .package(path: "../Inkstone_OSNeutral_LibVanguard"),
  ],
  targets: [
    // 提供 IOKit HID 系統服務的 C 介面（IOReturn 與 IOHIDGetModifierLockState／
    // IOHIDSetModifierLockState 宣告），供 `CapsLockToggler` 透過 Swift 呼叫。
    .target(
      name: "CapsLockToggler",
      path: "Sources/CapsLockToggler",
      cSettings: [
        .headerSearchPath("include"),
      ]
    ),
    .target(
      name: "ModifierKey",
      dependencies: [
        "CapsLockToggler",
        .product(name: "Vanguard", package: "Inkstone_OSNeutral_LibVanguard"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self), // set Default Actor Isolation
      ]
    ),
  ]
)
