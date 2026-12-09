// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HADesignSystem",
    platforms: [
        .iOS(.v16),
        .macOS("26.0"),
        .watchOS(.v9),
    ],
    products: [
        .library(name: "HADesignSystem", targets: ["HADesignSystem"]),
    ],
    dependencies: [
        .package(url: "https://github.com/SFSafeSymbols/SFSafeSymbols", .upToNextMajor(from: "7.0.0")),
        .package(path: "../HAIconic"),
        // Native macOS build only: AppKit stand-ins for the UIKit types used here.
        .package(path: "../../Mac/Packages/UIKitShim"),
    ],
    targets: [
        .target(
            name: "HADesignSystem",
            dependencies: [
                "SFSafeSymbols",
                "HAIconic",
                .product(name: "HAMacUIKit", package: "UIKitShim", condition: .when(platforms: [.macOS])),
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "HADesignSystemTests",
            dependencies: ["HADesignSystem"],
            path: "Tests"
        ),
    ]
)
