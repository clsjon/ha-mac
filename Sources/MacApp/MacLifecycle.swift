import AppKit
import PromiseKit
import Shared

/// Keeps the server connections and sensor updates going, as upstream's LifecycleManager does for
/// Catalyst: connect at launch once the network (SSID) is known, reconnect when the app becomes
/// active, periodic sensor updates in between.
@MainActor
final class MacLifecycle {
    static let shared = MacLifecycle()

    private let periodicUpdateManager = PeriodicUpdateManager(applicationStateGetter: { .active })
    private var observers: [NSObjectProtocol] = []

    func start() {
        Task {
            await Current.connectivity.refreshNetworkInformation()
            periodicUpdateManager.connectAPI(reason: .cold)
        }

        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { _ in
            Task { @MainActor in MacLifecycle.shared.periodicUpdateManager.connectAPI(reason: .warm) }
        })

        // A new server (onboarding) gets its connection and first sensor update straight away.
        observers.append(NotificationCenter.default.addObserver(
            forName: HomeAssistantAPI.didConnectNotification, object: nil, queue: .main
        ) { _ in
            Task { @MainActor in MacNotificationManager.shared.start() }
        })
    }
}
