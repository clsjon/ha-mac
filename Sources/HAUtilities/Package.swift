// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HAUtilities",
    platforms: [
        .iOS(.v16),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "HAUtilities", targets: ["HAUtilities"]),
    ],
    dependencies: [
        // Native macOS build only: AppKit stand-ins for the UIKit types used here.
        .package(path: "../../Mac/Packages/UIKitShim"),
    ],
    targets: [
        .target(
            name: "HAUtilities",
            dependencies: [
                .product(name: "HAMacUIKit", package: "UIKitShim", condition: .when(platforms: [.macOS])),
            ],
            path: "Sources"
        ),
    ]
)
