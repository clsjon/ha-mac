import AppKit
import HAKit
import PromiseKit
import Shared
import UserNotifications

/// Notifications for the native Mac app. There is no APNs relay for a self-signed build, so every
/// notification arrives over Home Assistant's websocket push channel (`LocalPushManager`, one per
/// server) while the app runs; the device registers as websocket-only (HAAPI, `app_data`).
/// Commands, actions and tap routing follow upstream's NotificationManager.
@MainActor
final class MacNotificationManager: NSObject {
    static let shared = MacNotificationManager()

    private let commandManager = NotificationCommandManager()
    private var localPushManagers: PerServerContainer<LocalPushManager>?
    private var hasRequestedAuthorization = false

    override private init() {
        super.init()
    }

    /// Safe to call again (on every server connection): sets up once, then makes sure each
    /// server has its push channel and that notifications were asked for once a server exists.
    func start() {
        if localPushManagers == nil {
            UNUserNotificationCenter.current().delegate = self
            NotificationCategory.setupObserver()
            localPushManagers = .init { [weak self] server in
                let manager = LocalPushManager(server: server)
                manager.delegate = self
                return .init(manager)
            }
        }
        for server in Current.servers.all {
            _ = localPushManagers?[server]
        }
        if !Current.servers.all.isEmpty, !hasRequestedAuthorization {
            hasRequestedAuthorization = true
            requestAuthorization()
        }
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            Current.Log.info("notification authorization granted: \(granted), error: \(String(describing: error))")
        }
    }

    func state(for server: Server) -> LocalPushManager.State? {
        localPushManagers?[server].state
    }

    private func handleCommand(_ userInfo: [AnyHashable: Any]) -> Bool {
        guard let hadict = userInfo["homeassistant"] as? [String: Any], hadict["command"] is String else {
            return false
        }
        commandManager.handle(userInfo).cauterize()
        return true
    }

    /// Opens the URL a notification carries (`url`/`uri` in its data) in the frontend.
    private func openURL(from userInfo: [AnyHashable: Any], server: Server) {
        guard let raw = (userInfo["url"] as? String) ?? (userInfo["uri"] as? String) else { return }
        if let url = URL(string: raw), let scheme = url.scheme, ["http", "https"].contains(scheme),
           !ServerOriginValidator(server: server).isAllowedOrigin(
               scheme: scheme, host: url.host ?? "", port: url.port ?? 0
           ) {
            NSWorkspace.shared.open(url)
            return
        }
        NotificationCenter.default.post(
            name: .macOpenFrontendPath,
            object: nil,
            userInfo: ["server": server.identifier.rawValue, "path": raw]
        )
    }
}

extension MacNotificationManager: LocalPushManagerDelegate {
    nonisolated func localPushManager(_ manager: LocalPushManager, didReceiveRemoteNotification userInfo: [AnyHashable: Any]) {
        Current.Log.verbose("local push command: \(LogRedaction.redactValues(in: userInfo))")
        Task { @MainActor in
            commandManager.handle(userInfo).cauterize()
        }
    }
}

extension MacNotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let userInfo = notification.request.content.userInfo
        Task { @MainActor in
            if handleCommand(userInfo) {
                completionHandler([])
            } else {
                completionHandler([.banner, .list, .sound, .badge])
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        Task { @MainActor in
            defer { completionHandler() }
            guard response.actionIdentifier != UNNotificationDismissActionIdentifier else { return }

            if let minutes = NotificationSnoozeAction.minutes(fromActionIdentifier: response.actionIdentifier) {
                Current.notificationDispatcher.reschedule(response.notification.request.content, after: TimeInterval(minutes) * 60)
                return
            }

            let content = response.notification.request.content
            _ = handleCommand(content.userInfo)

            guard let server = Current.servers.server(for: content) else {
                Current.Log.info("notification response for an unknown server")
                return
            }

            if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
                NSApp.activate()
                openURL(from: content.userInfo, server: server)
            }

            if let info = HomeAssistantAPI.PushActionInfo(response: response) {
                Current.api(for: server)?.handlePushAction(for: info).catch { error in
                    Current.Log.error("notification action failed: \(error)")
                }
            }
        }
    }
}

extension Notification.Name {
    /// userInfo: "server" (identifier), "path" (frontend path or URL).
    static let macOpenFrontendPath = Notification.Name("HAMacOpenFrontendPath")
}
