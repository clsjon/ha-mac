import Shared
import SwiftUI
import WebKit

/// One server's frontend: the web view, a loading cover and an error panel with Retry.
struct MacFrontendView: View {
    @StateObject private var controller: MacFrontendController

    init(server: Server) {
        _controller = StateObject(wrappedValue: MacFrontendController(server: server))
    }

    var body: some View {
        ZStack {
            MacWebView(webView: controller.webView)
                .opacity(controller.loadError == nil ? 1 : 0)
            if let error = controller.loadError {
                ContentUnavailableView {
                    Label("Can't reach \(controller.server.info.name)", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(error)
                } actions: {
                    Button("Retry") { controller.load() }
                        .keyboardShortcut(.defaultAction)
                }
            } else if controller.isLoading {
                ProgressView()
                    .controlSize(.large)
            }
        }
        .focusedSceneObject(controller)
        .onReceive(NotificationCenter.default.publisher(for: .macOpenFrontendPath)) { note in
            guard let info = note.userInfo, info["server"] as? String == controller.server.identifier.rawValue,
                  let path = info["path"] as? String else { return }
            controller.navigate(toPath: path)
        }
        .onAppear { controller.load() }
        .onDisappear { controller.retire() }
    }
}

/// Hosts the controller's WKWebView. The view is created once by the controller and survives
/// SwiftUI re-renders.
struct MacWebView: NSViewRepresentable {
    let webView: WKWebView

    func makeNSView(context: Context) -> WKWebView { webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
