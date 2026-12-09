#if os(macOS)
import Foundation

// Macs have no motion coprocessor or barometer: every stand-in reports "not available", so the
// activity, pedometer and pressure sensors stay off, as they do on Mac Catalyst.

public enum CMAuthorizationStatus: Int {
    case notDetermined, restricted, denied, authorized
}

public enum CMMotionActivityConfidence: Int {
    case low, medium, high
}

public class CMLogItem: NSObject {
    public var timestamp: TimeInterval { 0 }
}

public final class CMMotionActivity: CMLogItem {
    public var confidence: CMMotionActivityConfidence { .low }
    public var startDate: Date { Date() }
    public var unknown: Bool { true }
    public var stationary: Bool { false }
    public var walking: Bool { false }
    public var running: Bool { false }
    public var automotive: Bool { false }
    public var cycling: Bool { false }
}

public typealias CMMotionActivityQueryHandler = ([CMMotionActivity]?, Error?) -> Void

public final class CMMotionActivityManager: NSObject {
    public static func isActivityAvailable() -> Bool { false }
    public static func authorizationStatus() -> CMAuthorizationStatus { .restricted }

    public func queryActivityStarting(
        from start: Date,
        to end: Date,
        to queue: OperationQueue,
        withHandler handler: @escaping CMMotionActivityQueryHandler
    ) {
        queue.addOperation { handler(nil, nil) }
    }
}

public final class CMPedometerData: NSObject {
    @objc public var startDate: Date { Date() }
    @objc public var endDate: Date { Date() }
    @objc public var numberOfSteps: NSNumber { 0 }
    @objc public var distance: NSNumber? { nil }
    @objc public var floorsAscended: NSNumber? { nil }
    @objc public var floorsDescended: NSNumber? { nil }
    @objc public var currentPace: NSNumber? { nil }
    @objc public var currentCadence: NSNumber? { nil }
    @objc public var averageActivePace: NSNumber? { nil }
}

public typealias CMPedometerHandler = (CMPedometerData?, Error?) -> Void

public final class CMPedometer: NSObject {
    public static func isStepCountingAvailable() -> Bool { false }
    public static func authorizationStatus() -> CMAuthorizationStatus { .restricted }

    public func queryPedometerData(from start: Date, to end: Date, withHandler handler: @escaping CMPedometerHandler) {
        handler(nil, nil)
    }
}

public final class CMAltitudeData: CMLogItem {
    public var relativeAltitude: NSNumber { 0 }
    public var pressure: NSNumber { 0 }
}

public typealias CMAltitudeHandler = (CMAltitudeData?, Error?) -> Void

public final class CMAltimeter: NSObject {
    public static func isRelativeAltitudeAvailable() -> Bool { false }
    public static func authorizationStatus() -> CMAuthorizationStatus { .restricted }
    public func startRelativeAltitudeUpdates(to queue: OperationQueue, withHandler handler: @escaping CMAltitudeHandler) {}
    public func stopRelativeAltitudeUpdates() {}
}
#endif
