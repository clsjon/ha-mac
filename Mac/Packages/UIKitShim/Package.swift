// swift-tools-version:5.9
// HAMacUIKit: for the native macOS build only. It re-exports AppKit and maps the few UIKit types
// the shared Home Assistant code uses onto their AppKit counterparts; upstream files import it
// instead of UIKit where UIKit is missing (see Mac/Tools/apply_mac_imports.py). iOS and Catalyst
// never link it (the packages that use it depend on it with `.when(platforms: [.macOS])`).
import PackageDescription

let package = Package(
    name: "UIKitShim",
    platforms: [.macOS("26.0"), .iOS(.v16), .watchOS(.v9)],
    products: [
        .library(name: "HAMacUIKit", targets: ["HAMacUIKit"]),
    ],
    targets: [
        .target(name: "HAMacUIKit", path: "Sources/HAMacUIKit"),
    ]
)
