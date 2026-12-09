#if os(macOS)
@_exported import AppKit
@_exported import UserNotifications

public typealias UIColor = NSColor
public typealias UIImage = NSImage
public typealias UIFont = NSFont
public typealias UIEdgeInsets = NSEdgeInsets
public typealias UIView = NSView
public typealias UIViewController = NSViewController
public typealias UIWindow = NSWindow
public typealias UIEvent = NSEvent
public typealias UIImageView = NSImageView
public typealias UIBezierPath = NSBezierPath
public typealias UIResponder = NSResponder

public extension NSResponder {
    // No software keyboard on a Mac: these never fire.
    static let keyboardWillShowNotification = Notification.Name("UIKeyboardWillShowNotification")
    static let keyboardWillHideNotification = Notification.Name("UIKeyboardWillHideNotification")
    static let keyboardDidShowNotification = Notification.Name("UIKeyboardDidShowNotification")
    static let keyboardDidHideNotification = Notification.Name("UIKeyboardDidHideNotification")
    static let keyboardFrameEndUserInfoKey = "UIKeyboardFrameEndUserInfoKey"
}

public extension NSEdgeInsets {
    static var zero: NSEdgeInsets { NSEdgeInsetsZero }
}

public extension CGRect {
    /// UIKit's `CGRect.inset(by:)` (top-down insets).
    func inset(by insets: NSEdgeInsets) -> CGRect {
        CGRect(
            x: origin.x + insets.left,
            y: origin.y + insets.top,
            width: size.width - insets.left - insets.right,
            height: size.height - insets.top - insets.bottom
        )
    }
}

/// UIKit's `UITraitCollection`, built from an AppKit appearance.
public final class UITraitCollection: NSObject {
    public let userInterfaceStyle: UIUserInterfaceStyle
    public var userInterfaceIdiom: UIUserInterfaceIdiom { .mac }
    public var displayScale: CGFloat { NSScreen.main?.backingScaleFactor ?? 2 }

    public init(appearance: NSAppearance) {
        userInterfaceStyle = appearance.userInterfaceStyle
    }

    public init(userInterfaceStyle: UIUserInterfaceStyle) {
        self.userInterfaceStyle = userInterfaceStyle
    }

    public static var current: UITraitCollection {
        UITraitCollection(appearance: NSApp?.effectiveAppearance ?? NSAppearance.currentDrawing())
    }
}
#endif
