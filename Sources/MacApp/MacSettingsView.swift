import Shared
import SwiftUI

/// The app's Settings window (⌘,).
struct MacSettingsView: View {
    var body: some View {
        TabView {
            MacGeneralSettingsView()
                .tabItem { Label("General", systemImage: "gearshape") }
            MacSensorsSettingsView()
                .tabItem { Label("Sensors", systemImage: "sensor") }
            MacServersSettingsView()
                .tabItem { Label("Servers", systemImage: "server.rack") }
        }
        .frame(width: 600, height: 520)
    }
}

struct MacGeneralSettingsView: View {
    @ObservedObject private var menuBar = MacMenuBarModel.shared
    @EnvironmentObject private var store: MacServerStore
    @State private var templateServer: String = Current.settingsStore.menuItemTemplate?.server.identifier.rawValue ?? ""
    @State private var template: String = Current.settingsStore.menuItemTemplate?.template ?? ""

    var body: some View {
        Form {
            Section {
                Picker("Show Home Assistant in", selection: visibility) {
                    ForEach(SettingsStore.LocationVisibility.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                Toggle("Open at login", isOn: launchAtLogin)
            }

            Section {
                Picker("Server", selection: $templateServer) {
                    Text("None").tag("")
                    ForEach(store.servers, id: \.identifier) { server in
                        Text(server.info.name).tag(server.identifier.rawValue)
                    }
                }
                TextField("Template", text: $template, prompt: Text("{{ states('sensor.outdoor_temperature') }}°"))
                    .font(.system(.body, design: .monospaced))
                    .onSubmit(saveTemplate)
                Button("Apply", action: saveTemplate)
            } header: {
                Text("Menu bar text")
            } footer: {
                Text("A Home Assistant template, rendered live next to the menu bar icon.")
                    .foregroundStyle(.secondary)
            }
            .disabled(!menuBar.isStatusItemVisible)
        }
        .formStyle(.grouped)
    }

    private var visibility: Binding<SettingsStore.LocationVisibility> {
        Binding(get: { menuBar.visibility }, set: { menuBar.visibility = $0 })
    }

    private var launchAtLogin: Binding<Bool> {
        Binding(get: { menuBar.launchesAtLogin }, set: { menuBar.setLaunchesAtLogin($0) })
    }

    private func saveTemplate() {
        let server = store.servers.first { $0.identifier.rawValue == templateServer }
        Current.settingsStore.menuItemTemplate = server.map { ($0, template) }
        // The setter posts no change notification; re-apply directly.
        menuBar.apply()
    }
}

struct MacServersSettingsView: View {
    @EnvironmentObject private var store: MacServerStore

    var body: some View {
        Form {
            Section {
                ForEach(store.servers, id: \.identifier) { server in
                    LabeledContent(server.info.name) {
                        VStack(alignment: .trailing) {
                            if let url = server.info.connection.address(for: .internal) {
                                Text(url.absoluteString)
                            }
                            if let url = server.info.connection.address(for: .external) {
                                Text(url.absoluteString)
                            }
                        }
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
                LabeledContent("Registered as", value: Current.device.deviceName())
            }
        }
        .formStyle(.grouped)
    }
}
