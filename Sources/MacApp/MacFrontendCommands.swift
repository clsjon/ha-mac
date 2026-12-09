import SwiftUI

/// Menu-bar commands for the frontend in the key window.
struct MacFrontendCommands: Commands {
    @FocusedObject private var frontend: MacFrontendController?

    var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("Add Server…") {
                NotificationCenter.default.post(name: .macAddServer, object: nil)
            }
        }
        CommandGroup(after: .toolbar) {
            Button("Reload Page") { frontend?.reload() }
                .keyboardShortcut("r")
                .disabled(frontend == nil)
            Divider()
            Button("Actual Size") { frontend?.zoom(by: 0) }
                .keyboardShortcut("0")
                .disabled(frontend == nil)
            Button("Zoom In") { frontend?.zoom(by: 0.1) }
                .keyboardShortcut("+")
                .disabled(frontend == nil)
            Button("Zoom Out") { frontend?.zoom(by: -0.1) }
                .keyboardShortcut("-")
                .disabled(frontend == nil)
        }
        CommandMenu("Go") {
            Button("Back") { frontend?.webView.goBack() }
                .keyboardShortcut("[")
                .disabled(frontend == nil)
            Button("Forward") { frontend?.webView.goForward() }
                .keyboardShortcut("]")
                .disabled(frontend == nil)
            Divider()
            Button("Overview") { frontend?.navigate(toPath: "/lovelace/0") }
                .keyboardShortcut("1")
            Button("Energy") { frontend?.navigate(toPath: "/energy") }
            Button("Logbook") { frontend?.navigate(toPath: "/logbook") }
            Button("History") { frontend?.navigate(toPath: "/history") }
            Button("Settings") { frontend?.navigate(toPath: "/config/dashboard") }
                .keyboardShortcut(",", modifiers: [.command, .shift])
        }
    }
}
