#if os(macOS)
import CoreLocation

public extension CLAuthorizationStatus {
    /// iOS's when-in-use state (raw value 4). macOS only grants "always" (`.authorized`), so a Mac
    /// never reports this; it exists so the shared permission code compiles unchanged.
    static var authorizedWhenInUse: CLAuthorizationStatus { CLAuthorizationStatus(rawValue: 4) ?? .notDetermined }
}
#endif
