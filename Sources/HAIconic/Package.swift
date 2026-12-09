// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HAIconic",
    platforms: [
        .iOS(.v16),
        .macOS("26.0"),
        .watchOS(.v9),
    ],
    products: [
        .library(name: "HAIconic", targets: ["HAIconic"]),
    ],
    dependencies: [
        // Native macOS build only: AppKit stand-ins for the UIKit types used here.
        .package(path: "../../Mac/Packages/UIKitShim"),
    ],
    targets: [
        .target(
            name: "HAIconic",
            dependencies: [
                .product(name: "HAMacUIKit", package: "UIKitShim", condition: .when(platforms: [.macOS])),
            ],
            path: "Sources",
            resources: [
                .copy("Resources/MaterialDesignIcons.ttf"),
            ]
        ),
    ]
)
