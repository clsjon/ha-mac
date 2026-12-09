#if os(macOS)
import AppKit

/// UIKit's haptic generators, played on a Force Touch trackpad where there is one.
public class UIFeedbackGenerator {
    public init() {}
    public func prepare() {}

    func perform(_ pattern: NSHapticFeedbackManager.FeedbackPattern) {
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }
}

public final class UIImpactFeedbackGenerator: UIFeedbackGenerator {
    public enum FeedbackStyle: Int { case light, medium, heavy, soft, rigid }

    private let style: FeedbackStyle

    public init(style: FeedbackStyle = .medium) {
        self.style = style
        super.init()
    }

    public func impactOccurred() { perform(.generic) }
    public func impactOccurred(intensity: CGFloat) { perform(.generic) }
}

public final class UINotificationFeedbackGenerator: UIFeedbackGenerator {
    public enum FeedbackType: Int { case success, warning, error }

    public func notificationOccurred(_ notificationType: FeedbackType) { perform(.levelChange) }
}

public final class UISelectionFeedbackGenerator: UIFeedbackGenerator {
    public func selectionChanged() { perform(.alignment) }
}
#endif
