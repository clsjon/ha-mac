#if os(macOS)
import ObjectiveC
import UserNotifications

private var accessibilityLabelKey: UInt8 = 0

public extension UNNotificationAttachment {
    /// On iOS every NSObject has `accessibilityLabel` (UIAccessibility); the shared code sets one
    /// on error attachments for the tests. Kept as an associated object here.
    var accessibilityLabel: String? {
        get { objc_getAssociatedObject(self, &accessibilityLabelKey) as? String }
        set { objc_setAssociatedObject(self, &accessibilityLabelKey, newValue, .OBJC_ASSOCIATION_COPY_NONATOMIC) }
    }
}
#endif
