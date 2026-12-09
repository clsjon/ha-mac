#if os(macOS)
import AppKit
import SwiftUI

public extension Color {
    /// UIKit's `Color(uiColor:)`.
    @_disfavoredOverload
    init(uiColor: NSColor) {
        self.init(nsColor: uiColor)
    }
}

public extension Image {
    /// UIKit's `Image(uiImage:)`.
    @_disfavoredOverload
    init(uiImage: NSImage) {
        self.init(nsImage: uiImage)
    }
}
#endif
