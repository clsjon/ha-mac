import AppKit
import HAKit
import Shared

/// Launch-time setup of the shared layer, the subset of upstream's AppDelegate that applies to a
/// Mac: icon font, defaults, models, the per-server connections.
final class MacAppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        MaterialDesignIcons.register()

        guard !Current.isRunningTests else { return }

        // swiftlint:disable prohibit_environment_assignment
        // A Mac app keeps running with its windows closed; background requests go out at once.
        Current.isBackgroundRequestsImmediate = { true }
        // swiftlint:enable prohibit_environment_assignment

        Current.clientEventStore.addEvent(ClientEvent(text: "Application Starting (native macOS)", type: .unknown))
        Current.Log.info("native macOS app starting, \(Current.servers.all.count) server(s)")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        MacDebugSnapshot.startIfRequested()
        #endif
        guard !Current.isRunningTests else { return }
        // As upstream's setupModels(): keeps the GRDB models (zones, entities) in sync.
        Current.modelManager.cleanup().cauterize()
        Current.modelManager.subscribe(isAppInForeground: { true })
        for api in Current.apis {
            api.connection.connect()
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        MacNativeAppDelegateSupport.terminationWillBegin()
        return .terminateNow
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MacNativeAppDelegateSupport.shouldHandleReopen(hasVisibleWindows: flag)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Keeps running for notifications and sensors (the menu-bar item arrives in phase 2).
        false
    }
}
