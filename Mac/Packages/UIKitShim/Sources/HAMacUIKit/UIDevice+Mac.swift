#if os(macOS)
import AppKit
import IOKit

public enum UIUserInterfaceIdiom: Int {
    case unspecified = -1, phone, pad, tv, carPlay, mac = 5, vision
}

public enum UIDeviceOrientation: Int {
    case unknown, portrait, portraitUpsideDown, landscapeLeft, landscapeRight, faceUp, faceDown
    public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
    public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
}

/// The parts of `UIDevice` the shared code reads, answered for this Mac.
public final class UIDevice {
    public static let current = UIDevice()

    public enum BatteryState: Int { case unknown, unplugged, charging, full }

    public static let batteryStateDidChangeNotification = Notification.Name("UIDeviceBatteryStateDidChangeNotification")
    public static let batteryLevelDidChangeNotification = Notification.Name("UIDeviceBatteryLevelDidChangeNotification")
    public static let orientationDidChangeNotification = Notification.Name("UIDeviceOrientationDidChangeNotification")

    public var name: String { Host.current().localizedName ?? ProcessInfo.processInfo.hostName }
    public var systemName: String { "macOS" }
    public var systemVersion: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    }

    /// The hardware model identifier, e.g. "Mac14,3".
    public var model: String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        guard size > 0 else { return "Mac" }
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.model", &buffer, &size, nil, 0)
        return String(cString: buffer)
    }

    public var localizedModel: String { model }
    public var userInterfaceIdiom: UIUserInterfaceIdiom { .mac }
    public var orientation: UIDeviceOrientation { .unknown }
    public var isBatteryMonitoringEnabled = false
    public var batteryState: BatteryState { .unknown }
    public var batteryLevel: Float { -1 }

    /// Stable per-install identifier, standing in for the vendor identifier.
    public var identifierForVendor: UUID? {
        let key = "HAMacIdentifierForVendor"
        if let stored = UserDefaults.standard.string(forKey: key), let uuid = UUID(uuidString: stored) {
            return uuid
        }
        let uuid = UUID()
        UserDefaults.standard.set(uuid.uuidString, forKey: key)
        return uuid
    }

    public func beginGeneratingDeviceOrientationNotifications() {}
    public func endGeneratingDeviceOrientationNotifications() {}
}

/// The parts of `UIScreen` the shared code reads.
public final class UIScreen {
    public static let main = UIScreen()
    public static let brightnessDidChangeNotification = Notification.Name("UIScreenBrightnessDidChangeNotification")
    public static let capturedDidChangeNotification = Notification.Name("UIScreenCapturedDidChangeNotification")

    public var scale: CGFloat { NSScreen.main?.backingScaleFactor ?? 2 }
    public var bounds: CGRect { NSScreen.main?.frame ?? .zero }
    public var nativeBounds: CGRect { bounds }
    public var brightness: CGFloat = 1
    public var isCaptured: Bool { false }
}
#endif
