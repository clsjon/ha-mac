import Shared
import SwiftUI

/// The app's Settings window (⌘,). Phase 1: the server list; sensors, notifications and menu-bar
/// options arrive with phases 2 and 3.
struct MacSettingsView: View {
    @EnvironmentObject private var store: MacServerStore

    var body: some View {
        TabView {
            Form {
                Section("Servers") {
                    ForEach(store.servers, id: \.identifier) { server in
                        LabeledContent(server.info.name) {
                            Text(server.info.connection.address(for: .external)?.absoluteString
                                ?? server.info.connection.address(for: .internal)?.absoluteString
                                ?? "")
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                    Button("Add Server…") {
                        NotificationCenter.default.post(name: .macAddServer, object: nil)
                    }
                }
                Section("About") {
                    LabeledContent("Version", value: "\(AppConstants.version) (\(AppConstants.build))")
                    LabeledContent("Device name", value: Current.device.deviceName())
                }
            }
            .formStyle(.grouped)
            .tabItem { Label("General", systemImage: "gearshape") }
        }
        .frame(width: 520, height: 380)
    }
}
