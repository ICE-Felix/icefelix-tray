// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to
// build this package.

import PackageDescription

let package = Package(
  name: "icefelix_tray",
  platforms: [
    .macOS("10.15")
  ],
  products: [
    .library(name: "icefelix-tray", targets: ["icefelix_tray"])
  ],
  dependencies: [],
  targets: [
    .target(
      name: "icefelix_tray",
      dependencies: []
    )
  ]
)
