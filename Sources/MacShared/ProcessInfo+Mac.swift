#if os(macOS)
import Foundation

public extension ProcessInfo {
    /// iOS's `performExpiringActivity(withReason:using:)`. A Mac app is not suspended in the
    /// background, so the activity is never expired: the block runs once with `false` on a
    /// background queue, wrapped in an activity that keeps App Nap from throttling it.
    func performExpiringActivity(withReason reason: String, using block: @escaping @Sendable (Bool) -> Void) {
        let activity = beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: reason)
        DispatchQueue.global(qos: .userInitiated).async {
            block(false)
            ProcessInfo.processInfo.endActivity(activity)
        }
    }
}
#endif
