import Shared
import SwiftUI

/// Onboarding until a server exists, then the frontend of the selected server.
struct MacRootView: View {
    @EnvironmentObject private var store: MacServerStore
    @SceneStorage("serverIdentifier") private var serverIdentifier: String?
    @State private var isAddingServer = false

    var body: some View {
        Group {
            if store.servers.isEmpty {
                OnboardingNavigationView(onboardingStyle: .initial)
            } else if let server = selectedServer {
                MacFrontendView(server: server)
                    .id(server.identifier)
                    .navigationTitle(server.info.name)
            }
        }
        .toolbar {
            if store.servers.count > 1 {
                ToolbarItem(placement: .navigation) {
                    Picker("Server", selection: serverSelection) {
                        ForEach(store.servers, id: \.identifier) { server in
                            Text(server.info.name).tag(server.identifier.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
        }
        .sheet(isPresented: $isAddingServer) {
            OnboardingNavigationView(onboardingStyle: .secondary, shouldDismissOnSuccess: true)
                .frame(minWidth: 520, minHeight: 600)
        }
        .onReceive(NotificationCenter.default.publisher(for: .macAddServer)) { _ in
            isAddingServer = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .macSelectServer)) { note in
            if let identifier = note.object as? String {
                serverIdentifier = identifier
            }
        }
    }

    private var selectedServer: Server? {
        store.servers.first { $0.identifier.rawValue == serverIdentifier } ?? store.servers.first
    }

    private var serverSelection: Binding<String> {
        Binding(
            get: { selectedServer?.identifier.rawValue ?? "" },
            set: { serverIdentifier = $0 }
        )
    }
}

extension Notification.Name {
    static let macAddServer = Notification.Name("HAMacAddServer")
}
