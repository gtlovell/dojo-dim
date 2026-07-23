// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "DojoDim",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DojoDim", targets: ["DojoDim"])
    ],
    targets: [
        .executableTarget(
            name: "DojoDim",
            path: "Sources/DojoDim"
        )
    ],
    swiftLanguageModes: [.v5]
)
