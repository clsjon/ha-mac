#if os(macOS)
import AppKit

/// UIKit's `UIRectCorner`.
public struct UIRectCorner: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let topLeft = UIRectCorner(rawValue: 1 << 0)
    public static let topRight = UIRectCorner(rawValue: 1 << 1)
    public static let bottomLeft = UIRectCorner(rawValue: 1 << 2)
    public static let bottomRight = UIRectCorner(rawValue: 1 << 3)
    public static let allCorners: UIRectCorner = [.topLeft, .topRight, .bottomLeft, .bottomRight]
}

public extension NSBezierPath {
    /// UIKit's `UIBezierPath(roundedRect:byRoundingCorners:cornerRadii:)`, in UIKit's top-down
    /// coordinates (y grows downwards), which is what SwiftUI's `Path` expects.
    convenience init(roundedRect rect: CGRect, byRoundingCorners corners: UIRectCorner, cornerRadii: CGSize) {
        self.init()
        let maxRadius = min(rect.width, rect.height) / 2
        let r = min(cornerRadii.width, maxRadius)
        let tl = corners.contains(.topLeft) ? r : 0
        let tr = corners.contains(.topRight) ? r : 0
        let bl = corners.contains(.bottomLeft) ? r : 0
        let br = corners.contains(.bottomRight) ? r : 0

        move(to: CGPoint(x: rect.minX + tl, y: rect.minY))
        line(to: CGPoint(x: rect.maxX - tr, y: rect.minY))
        if tr > 0 {
            appendArc(withCenter: CGPoint(x: rect.maxX - tr, y: rect.minY + tr), radius: tr, startAngle: 270, endAngle: 360)
        }
        line(to: CGPoint(x: rect.maxX, y: rect.maxY - br))
        if br > 0 {
            appendArc(withCenter: CGPoint(x: rect.maxX - br, y: rect.maxY - br), radius: br, startAngle: 0, endAngle: 90)
        }
        line(to: CGPoint(x: rect.minX + bl, y: rect.maxY))
        if bl > 0 {
            appendArc(withCenter: CGPoint(x: rect.minX + bl, y: rect.maxY - bl), radius: bl, startAngle: 90, endAngle: 180)
        }
        line(to: CGPoint(x: rect.minX, y: rect.minY + tl))
        if tl > 0 {
            appendArc(withCenter: CGPoint(x: rect.minX + tl, y: rect.minY + tl), radius: tl, startAngle: 180, endAngle: 270)
        }
        close()
    }
}

/// UIKit's `UISwipeGestureRecognizer`, for the gesture settings model (the Mac app maps trackpad
/// swipes onto these directions itself).
open class UISwipeGestureRecognizer: NSObject {
    public struct Direction: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let right = Direction(rawValue: 1 << 0)
        public static let left = Direction(rawValue: 1 << 1)
        public static let up = Direction(rawValue: 1 << 2)
        public static let down = Direction(rawValue: 1 << 3)
    }

    open var direction: Direction = .right
    open var numberOfTouchesRequired: Int = 1
}

public extension NSImage {
    enum Orientation: Int { case up, down, left, right, upMirrored, downMirrored, leftMirrored, rightMirrored }

    var imageOrientation: Orientation { .up }

    /// UIKit's `UIImage(cgImage:scale:orientation:)`: size in points is pixels / scale.
    convenience init(cgImage: CGImage, scale: CGFloat, orientation: Orientation) {
        let scale = scale > 0 ? scale : 1
        self.init(cgImage: cgImage, size: CGSize(width: CGFloat(cgImage.width) / scale, height: CGFloat(cgImage.height) / scale))
    }
}
#endif
