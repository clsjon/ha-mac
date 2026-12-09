#if os(macOS)
import AppKit

public extension NSColor {
    /// UIKit's `UIColor(dynamicProvider:)`: resolved against the effective appearance when drawn.
    convenience init(dynamicProvider: @escaping (UITraitCollection) -> NSColor) {
        self.init(name: nil) { appearance in dynamicProvider(UITraitCollection(appearance: appearance)) }
    }

    /// UIKit's `resolvedColor(with:)`.
    func resolvedColor(with traitCollection: UITraitCollection) -> NSColor {
        var resolved = self
        let appearance = NSAppearance(named: traitCollection.userInterfaceStyle == .dark ? .darkAqua : .aqua)
        appearance?.performAsCurrentDrawingAppearance {
            resolved = self.usingColorSpace(.sRGB) ?? self
        }
        return resolved
    }

    /// UIKit's `getRed(_:green:blue:alpha:)` returns false for colours that are not RGB;
    /// AppKit's returns nothing and raises instead, so convert to sRGB first.
    @_disfavoredOverload
    func getRed(
        _ red: UnsafeMutablePointer<CGFloat>?,
        green: UnsafeMutablePointer<CGFloat>?,
        blue: UnsafeMutablePointer<CGFloat>?,
        alpha: UnsafeMutablePointer<CGFloat>?
    ) -> Bool {
        guard let rgb = usingColorSpace(.sRGB) else { return false }
        (rgb as NSColor).getRed(red, green: green, blue: blue, alpha: alpha) as Void
        return true
    }

    /// UIKit's `getWhite(_:alpha:)`, Bool-returning like `getRed`.
    @_disfavoredOverload
    func getWhite(_ white: UnsafeMutablePointer<CGFloat>?, alpha: UnsafeMutablePointer<CGFloat>?) -> Bool {
        guard let gray = usingColorSpace(.genericGray) else { return false }
        (gray as NSColor).getWhite(white, alpha: alpha) as Void
        return true
    }

    /// UIKit's `getHue(_:saturation:brightness:alpha:)`, Bool-returning like `getRed`.
    @_disfavoredOverload
    func getHue(
        _ hue: UnsafeMutablePointer<CGFloat>?,
        saturation: UnsafeMutablePointer<CGFloat>?,
        brightness: UnsafeMutablePointer<CGFloat>?,
        alpha: UnsafeMutablePointer<CGFloat>?
    ) -> Bool {
        guard let rgb = usingColorSpace(.sRGB) else { return false }
        (rgb as NSColor).getHue(hue, saturation: saturation, brightness: brightness, alpha: alpha) as Void
        return true
    }

    static var label: NSColor { .labelColor }
    static var secondaryLabel: NSColor { .secondaryLabelColor }
    static var tertiaryLabel: NSColor { .tertiaryLabelColor }
    static var systemBackground: NSColor { .windowBackgroundColor }
    static var secondarySystemBackground: NSColor { .controlBackgroundColor }
    static var tertiarySystemBackground: NSColor { .underPageBackgroundColor }
    static var systemGroupedBackground: NSColor { .windowBackgroundColor }
    static var secondarySystemGroupedBackground: NSColor { .controlBackgroundColor }
    static var separator: NSColor { .separatorColor }
    static var link: NSColor { .linkColor }
}

public extension NSAppearance {
    /// Light or dark, as UIKit names it.
    var userInterfaceStyle: UIUserInterfaceStyle {
        bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light
    }
}

public enum UIUserInterfaceStyle: Int {
    case unspecified, light, dark
}
#endif
