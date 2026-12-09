import Shared
import SwiftUI

/// Sensors tab of the Settings window: the Mac's sensors for one server, each switched on or off
/// (all are off until switched on, as in upstream), on upstream's SensorListViewModel.
struct MacSensorsSettingsView: View {
    @EnvironmentObject private var store: MacServerStore
    @State private var serverIdentifier: String?

    var body: some View {
        VStack(spacing: 0) {
            if store.servers.count > 1 {
                Picker("Server", selection: $serverIdentifier) {
                    ForEach(store.servers, id: \.identifier) { server in
                        Text(server.info.name).tag(Optional(server.identifier.rawValue))
                    }
                }
                .padding([.horizontal, .top])
            }
            if let server = selectedServer {
                MacSensorList(server: server)
                    .id(server.identifier)
            } else {
                ContentUnavailableView("No server", systemImage: "server.rack")
            }
        }
    }

    private var selectedServer: Server? {
        store.servers.first { $0.identifier.rawValue == serverIdentifier } ?? store.servers.first
    }
}

private struct MacSensorList: View {
    @StateObject private var viewModel: SensorListViewModel

    init(server: Server) {
        _viewModel = StateObject(wrappedValue: SensorListViewModel(server: server))
    }

    var body: some View {
        Form {
            Section {
                ForEach(viewModel.filteredSensors, id: \.UniqueID) { sensor in
                    Toggle(isOn: binding(for: sensor)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(sensor.Name ?? sensor.UniqueID ?? "")
                            if viewModel.isEnabled(sensor), let state = sensor.StateDescription {
                                Text(state)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            } header: {
                HStack {
                    Text("Sensors")
                    Spacer()
                    Button(viewModel.allSensorsEnabled ? "Turn All Off" : "Turn All On") {
                        viewModel.updateAllSensors(isEnabled: !viewModel.allSensorsEnabled)
                    }
                    .buttonStyle(.link)
                }
            } footer: {
                if let date = viewModel.lastUpdateDate {
                    Text("Last update \(date.formatted(date: .omitted, time: .standard))")
                        .foregroundStyle(.secondary)
                }
            }
            if !viewModel.filteredUnavailableSensors.isEmpty {
                Section("Not available on this Mac") {
                    ForEach(viewModel.filteredUnavailableSensors, id: \.UniqueID) { sensor in
                        Text(sensor.Name ?? sensor.UniqueID ?? "")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .searchable(text: $viewModel.searchTerm)
        .toolbar {
            Button("Update Now") { viewModel.refresh() }
        }
        .onAppear { viewModel.refresh() }
        .alert(viewModel.alertMessage ?? "", isPresented: $viewModel.showAlert) {}
    }

    private func binding(for sensor: WebhookSensor) -> Binding<Bool> {
        Binding(
            get: { viewModel.isEnabled(sensor) },
            set: { viewModel.setEnabled($0, for: sensor) }
        )
    }
}
