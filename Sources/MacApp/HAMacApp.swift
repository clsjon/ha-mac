import Shared
import SwiftUI

/// The native macOS Home Assistant app: a window per server with the frontend in a WKWebView,
/// upstream's onboarding when no server is set up yet.
@main
struct HAMacApp: App {
    @NSApplicationDelegateAdaptor(MacAppDelegate.self) private var appDelegate
    @StateObject private var servers = MacServerStore()

    var body: some Scene {
        WindowGroup(id: "main") {
            MacRootView()
                .environmentObject(servers)
                .frame(minWidth: 480, minHeight: 360)
        }
        .defaultSize(width: 1200, height: 800)
        .commands {
            MacFrontendCommands()
        }

        Settings {
            MacSettingsView()
                .environmentObject(servers)
        }
    }
}
