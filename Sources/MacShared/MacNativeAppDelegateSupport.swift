#if os(macOS)
import AppKit

/// What MacBridge swizzles into the Catalyst app's delegate, for the native app's own
/// `NSApplicationDelegate` to call.
public enum MacNativeAppDelegateSupport {
    /// Call from `applicationShouldTerminate(_:)` before answering: shared code queues its last
    /// background work (sensor updates, database writes) on this notification.
    public static func terminationWillBegin() {
        NotificationCenter.default.post(.init(name: MacBridgeAppDelegateHandler.terminationWillBeginNotification))
    }

    /// Call from `applicationShouldHandleReopen(_:hasVisibleWindows:)`; returns what to answer.
    public static func shouldHandleReopen(hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows, MacBridgeAppDelegateHandler.reopenHandler?() == true {
            return false
        }
        return true
    }
}
#endif
