import Combine
import Shared

/// Publishes `Current.servers` to SwiftUI.
@MainActor
final class MacServerStore: ObservableObject, ServerObserver {
    @Published private(set) var servers: [Server] = []

    init() {
        servers = Current.servers.all
        Current.servers.add(observer: self)
    }

    nonisolated func serversDidChange(_ serverManager: ServerManager) {
        Task { @MainActor in
            self.servers = Current.servers.all
        }
    }
}
