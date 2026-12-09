#if os(macOS)
import AppKit

/// UIKit's `UIGraphicsBeginImageContext…` stack: each level is a top-down bitmap context made
/// current for AppKit drawing (`NSAttributedString.draw(in:)`, `NSBezierPath`, …).
private final class ImageContextStack {
    struct Level {
        let context: CGContext
        let size: CGSize
    }

    static var levels: [Level] = []
}

public func UIGraphicsBeginImageContextWithOptions(_ size: CGSize, _ opaque: Bool, _ scale: CGFloat) {
    let scale = scale > 0 ? scale : (NSScreen.main?.backingScaleFactor ?? 2)
    let width = max(1, Int((size.width * scale).rounded(.up)))
    let height = max(1, Int((size.height * scale).rounded(.up)))
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
              data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
              space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          ) else {
        return
    }
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: scale, y: -scale)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
    ImageContextStack.levels.append(.init(context: context, size: size))
}

public func UIGraphicsBeginImageContext(_ size: CGSize) {
    UIGraphicsBeginImageContextWithOptions(size, false, 1)
}

public func UIGraphicsGetImageFromCurrentImageContext() -> NSImage? {
    guard let level = ImageContextStack.levels.last, let image = level.context.makeImage() else { return nil }
    return NSImage(cgImage: image, size: level.size)
}

public func UIGraphicsEndImageContext() {
    guard ImageContextStack.levels.popLast() != nil else { return }
    NSGraphicsContext.restoreGraphicsState()
}

public extension NSFont {
    /// UIKit's `UIFont.familyNames`.
    static var familyNames: [String] { NSFontManager.shared.availableFontFamilies }
}
#endif

#if os(macOS)
public func UIGraphicsGetCurrentContext() -> CGContext? {
    NSGraphicsContext.current?.cgContext
}
#endif

#if os(macOS)
public extension NSFont {
    /// UIKit's `UIFont.lineHeight`.
    var lineHeight: CGFloat { ceil(ascender - descender + leading) }
}
#endif
