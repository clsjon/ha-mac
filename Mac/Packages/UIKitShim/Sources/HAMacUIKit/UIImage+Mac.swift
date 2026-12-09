#if os(macOS)
import AppKit

public extension NSImage {
    convenience init?(systemName: String) {
        self.init(systemSymbolName: systemName, accessibilityDescription: nil)
    }

    /// UIKit's `UIImage(cgImage:)`.
    convenience init(cgImage: CGImage) {
        self.init(cgImage: cgImage, size: .zero)
    }

    /// UIKit's `cgImage` property.
    var cgImage: CGImage? {
        var rect = CGRect(origin: .zero, size: size)
        return cgImage(forProposedRect: &rect, context: nil, hints: nil)
    }

    var scale: CGFloat { 1 }

    func pngData() -> Data? {
        guard let cgImage else { return nil }
        return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
    }

    func jpegData(compressionQuality: CGFloat) -> Data? {
        guard let cgImage else { return nil }
        return NSBitmapImageRep(cgImage: cgImage)
            .representation(using: .jpeg, properties: [.compressionFactor: compressionQuality])
    }

    enum RenderingMode: Int { case automatic, alwaysOriginal, alwaysTemplate }

    func withRenderingMode(_ mode: RenderingMode) -> NSImage {
        guard let copy = copy() as? NSImage else { return self }
        copy.isTemplate = mode == .alwaysTemplate
        return copy
    }
}

/// UIKit's `UIGraphicsImageRenderer`, for the drawing the icon code does.
public final class UIGraphicsImageRendererFormat {
    public var scale: CGFloat = NSScreen.main?.backingScaleFactor ?? 2
    public var opaque = false
    public init() {}
    public static func `default`() -> UIGraphicsImageRendererFormat { .init() }
    public static func preferred() -> UIGraphicsImageRendererFormat { .init() }
}

public final class UIGraphicsImageRendererContext {
    public let cgContext: CGContext
    init(cgContext: CGContext) { self.cgContext = cgContext }

    /// Fills with the current fill colour (`UIColor.setFill()`).
    public func fill(_ rect: CGRect) {
        rect.fill()
    }

    public func stroke(_ rect: CGRect) {
        rect.frame()
    }
}

public final class UIGraphicsImageRenderer {
    let size: CGSize
    let format: UIGraphicsImageRendererFormat

    public init(size: CGSize, format: UIGraphicsImageRendererFormat = .default()) {
        self.size = size
        self.format = format
    }

    public convenience init(bounds: CGRect, format: UIGraphicsImageRendererFormat = .default()) {
        self.init(size: bounds.size, format: format)
    }

    public func image(actions: (UIGraphicsImageRendererContext) -> Void) -> NSImage {
        let scale = format.scale > 0 ? format.scale : 2
        let width = Int((size.width * scale).rounded(.up))
        let height = Int((size.height * scale).rounded(.up))
        guard width > 0, height > 0,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            return NSImage(size: size)
        }
        // UIKit draws top-down in points.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        actions(UIGraphicsImageRendererContext(cgContext: context))
        NSGraphicsContext.restoreGraphicsState()
        guard let image = context.makeImage() else { return NSImage(size: size) }
        return NSImage(cgImage: image, size: size)
    }

    public func pngData(actions: (UIGraphicsImageRendererContext) -> Void) -> Data {
        image(actions: actions).pngData() ?? Data()
    }
}


public func UIRectFill(_ rect: CGRect) {
    rect.fill()
}
#endif
