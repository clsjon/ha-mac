import AppKit
import HAKit
import ServiceManagement
import Shared

/// The menu-bar item and the app's presence (Dock, menu bar or both), with the same settings as
/// the Catalyst app (`SettingsStore.locationVisibility`, `menuItemTemplate`). The item itself is
/// upstream's AppKit status item in MacBridge, configured as the Catalyst app's StatusItemManager does.
@MainActor
final class MacMenuBarModel: ObservableObject {
    static let shared = MacMenuBarModel()

    @Published private(set) var isStatusItemVisible = Current.settingsStore.locationVisibility.isStatusItemVisible
    @Published private(set) var launchesAtLogin = SMAppService.mainApp.status == .enabled

    private var titleSubscription: HACancellable?
    private var subscribedTemplate: (server: Identifier<Server>, template: String)?

    private init() {
        NotificationCenter.default.addObserver(
            forName: SettingsStore.menuRelatedSettingDidChange, object: nil, queue: .main
        ) { _ in
            Task { @MainActor in MacMenuBarModel.shared.apply() }
        }
        NotificationCenter.default.addObserver(
            forName: HomeAssistantAPI.didConnectNotification, object: nil, queue: .main
        ) { _ in
            Task { @MainActor in MacMenuBarModel.shared.refreshTitle(force: true) }
        }
    }

    /// Applies the visibility setting, (re)builds the item and (re)subscribes its title template.
    func apply() {
        let visibility = Current.settingsStore.locationVisibility
        isStatusItemVisible = visibility.isStatusItemVisible
        Current.macBridge.activationPolicy = visibility.isDockVisible ? .regular : .accessory
        Current.macBridge.configureStatusItem(using: configuration())
        refreshTitle(force: false)
    }

    var visibility: SettingsStore.LocationVisibility {
        get { Current.settingsStore.locationVisibility }
        set {
            Current.settingsStore.locationVisibility = newValue
            objectWillChange.send()
        }
    }

    func setLaunchesAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            Current.Log.error("launch at login \(enabled ? "register" : "unregister") failed: \(error)")
        }
        launchesAtLogin = SMAppService.mainApp.status == .enabled
    }

    // MARK: Status item

    private func configuration() -> AppMacBridgeStatusItemConfiguration {
        var items: [MacBridgeStatusItemMenuItem] = [
            AppMacBridgeStatusItemMenuItem(name: "Open Home Assistant") { info in
                Self.showMainWindow()
                info.activate()
            },
        ]
        let servers = Current.servers.all
        if servers.count > 1 {
            items.append(AppMacBridgeStatusItemMenuItem.separator())
            for server in servers {
                items.append(AppMacBridgeStatusItemMenuItem(name: server.info.name) { info in
                    NotificationCenter.default.post(name: .macSelectServer, object: server.identifier.rawValue)
                    Self.showMainWindow()
                    info.activate()
                })
            }
        }
        items.append(AppMacBridgeStatusItemMenuItem.separator())
        items.append(AppMacBridgeStatusItemMenuItem(
            name: "Settings…",
            keyEquivalentModifier: [.command],
            keyEquivalent: ","
        ) { info in
            info.activate()
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        })
        items.append(AppMacBridgeStatusItemMenuItem(
            name: "Quit Home Assistant",
            keyEquivalentModifier: [.command],
            keyEquivalent: "q"
        ) { info in
            info.terminate()
        })

        return AppMacBridgeStatusItemConfiguration(
            isVisible: isStatusItemVisible,
            imageName: Asset.statusItemIcon.name,
            imageBundle: Bundle(for: AppEnvironment.self),
            accessibilityLabel: "Home Assistant",
            items: items,
            primaryActionHandler: { info in
                if info.isActive, info.hasWindows {
                    info.deactivate()
                } else {
                    Self.showMainWindow()
                    info.activate()
                }
            }
        )
    }

    /// Brings the main window forward, or has SwiftUI open one (a reopen event, as a Dock click).
    static func showMainWindow() {
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true }) {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
        } else {
            NSApp.activate()
            NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: .init())
        }
    }

    // MARK: Title template

    private func refreshTitle(force: Bool) {
        guard isStatusItemVisible,
              let (server, template) = Current.settingsStore.menuItemTemplate,
              !template.isEmpty,
              let api = Current.api(for: server) else {
            titleSubscription?.cancel()
            titleSubscription = nil
            subscribedTemplate = nil
            Current.macBridge.configureStatusItem(title: "")
            return
        }
        if !force, let subscribedTemplate,
           subscribedTemplate.server == server.identifier, subscribedTemplate.template == template {
            return
        }
        titleSubscription?.cancel()
        subscribedTemplate = (server.identifier, template)
        titleSubscription = api.connection.subscribe(
            to: .renderTemplate(template),
            initiated: { result in
                if case let .failure(error) = result {
                    Current.Log.error("menu bar title template failed: \(error)")
                }
            },
            handler: { _, response in
                let text = String(describing: response.result)
                DispatchQueue.main.async { Current.macBridge.configureStatusItem(title: text) }
            }
        )
    }
}

extension Notification.Name {
    static let macSelectServer = Notification.Name("HAMacSelectServer")
}
