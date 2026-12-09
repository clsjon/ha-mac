#if os(macOS)
import AppKit

/// The parts of `UIApplication` the shared code reads, mapped onto `NSApplication`.
public final class UIApplication {
    public static let shared = UIApplication()

    public enum State: Int { case active, inactive, background }

    public static let didBecomeActiveNotification = NSApplication.didBecomeActiveNotification
    public static let willResignActiveNotification = NSApplication.willResignActiveNotification
    /// A Mac app keeps running with no window; "background" here means it stopped being active.
    public static let didEnterBackgroundNotification = NSApplication.didResignActiveNotification
    public static let willEnterForegroundNotification = NSApplication.willBecomeActiveNotification
    public static let willTerminateNotification = NSApplication.willTerminateNotification
    public static let didFinishLaunchingNotification = NSApplication.didFinishLaunchingNotification
    public static let significantTimeChangeNotification = Notification.Name.NSSystemClockDidChange

    /// The app runs as long as the user is logged in (menu-bar item), so treat it as active
    /// whenever it runs; the shared code then does its foreground work (sensors, local push).
    public var applicationState: State { .active }

    public struct OpenExternalURLOptionsKey: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let universalLinksOnly = OpenExternalURLOptionsKey(rawValue: "UIApplicationOpenURLOptionUniversalLinksOnly")
    }

    public func open(
        _ url: URL,
        options: [OpenExternalURLOptionsKey: Any] = [:],
        completionHandler: ((Bool) -> Void)? = nil
    ) {
        let result = NSWorkspace.shared.open(url)
        completionHandler?(result)
    }

    public func canOpenURL(_ url: URL) -> Bool {
        NSWorkspace.shared.urlForApplication(toOpen: url) != nil
    }

    public static let openSettingsURLString = "x-apple.systempreferences:"
}

public struct UIBackgroundTaskIdentifier: RawRepresentable, Hashable {
    public var rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let invalid = UIBackgroundTaskIdentifier(rawValue: 0)
}
#endif
