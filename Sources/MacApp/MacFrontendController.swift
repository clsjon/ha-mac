import AppKit
import PromiseKit
import Shared
@preconcurrency import WebKit

/// Owns one server's WKWebView and answers the frontend's native bridge: the external auth
/// handshake and the external bus (config, connection state, theme). The Mac counterpart of
/// upstream's UIKit `WebViewController` + `WebViewScriptMessageHandler`, kept to what a Mac needs.
@MainActor
final class MacFrontendController: NSObject, ObservableObject {
    let server: Server
    let webView: WKWebView

    @Published private(set) var isLoading = true
    @Published private(set) var isConnected = false
    @Published private(set) var loadError: String?
    @Published private(set) var pageTitle: String?
    @Published private(set) var themeColor: NSColor?

    private var titleObservation: NSKeyValueObservation?

    init(server: Server) {
        self.server = server

        let config = WKWebViewConfiguration()
        config.applicationNameForUserAgent = HomeAssistantAPI.applicationNameForUserAgent
        config.defaultWebpagePreferences.preferredContentMode = .desktop
        config.preferences.isElementFullscreenEnabled = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController = WKUserContentController()

        webView = WKWebView(frame: .zero, configuration: config)
        webView.isInspectable = true
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsMagnification = true
        // Pinned at 100 %: the Catalyst app's private `viewScale` page zoom is a suspected cause of
        // the soft rendering this app is meant to avoid. Zoom goes through `pageZoom` instead.
        webView.pageZoom = 1

        super.init()

        let handler = SafeScriptMessageHandler(server: server, delegate: self)
        for name in MacFrontendMessage.allCases {
            config.userContentController.add(handler, name: name.rawValue)
        }
        config.userContentController.addUserScript(.init(
            source: """
                window.addEventListener("error", (e) => {
                    window.webkit.messageHandlers.logError.postMessage({
                        "message": JSON.stringify(e.message),
                        "filename": JSON.stringify(e.filename),
                        "lineno": JSON.stringify(e.lineno),
                        "colno": JSON.stringify(e.colno),
                    });
                });
            """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        ))

        webView.navigationDelegate = self
        webView.uiDelegate = self
        titleObservation = webView.observe(\.title) { [weak self] webView, _ in
            Task { @MainActor in self?.pageTitle = webView.title }
        }
    }

    // MARK: Loading

    func load() {
        loadError = nil
        isLoading = true
        Task {
            guard let url = await server.webviewURL() else {
                loadError = "No URL to reach \(server.info.name) from this network."
                isLoading = false
                return
            }
            Current.Log.info("loading frontend \(url)")
            webView.load(URLRequest(url: url))
        }
    }

    func reload() {
        if webView.url == nil {
            load()
        } else {
            webView.reload()
        }
    }

    func navigate(toPath path: String) {
        Task {
            guard let url = await server.webviewURL(from: path) else { return }
            webView.load(URLRequest(url: url))
        }
    }

    func zoom(by delta: CGFloat) {
        webView.pageZoom = delta == 0 ? 1 : min(3, max(0.5, webView.pageZoom + delta))
    }

    /// Stops the frontend when its window closes: blank page, no websocket left open.
    func retire() {
        webView.stopLoading()
        webView.loadHTMLString("", baseURL: nil)
    }

    // MARK: Bridge replies

    private func evaluate(_ script: String) {
        webView.evaluateJavaScript(script) { _, error in
            if let error {
                Current.Log.error("frontend script failed: \(error)")
            }
        }
    }

    private func sendExternalBus(_ message: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: message),
              let json = String(data: data, encoding: .utf8) else { return }
        evaluate("window.externalBus(\(json))")
    }

    private func handleGetExternalAuth(_ body: [String: Any]) {
        guard let callback = body["callback"] as? String else { return }
        let force = body["force"] as? Bool ?? false
        firstly {
            Current.api(for: server)?.tokenManager.authDictionaryForWebView(forceRefresh: force)
                ?? .init(error: HomeAssistantAPI.APIError.noAPIAvailable)
        }.done { [weak self] dictionary in
            guard let data = try? JSONSerialization.data(withJSONObject: dictionary),
                  let json = String(data: data, encoding: .utf8) else { return }
            self?.evaluate("\(callback)(true, \(json))")
        }.catch { [weak self] error in
            Current.Log.error("external auth failed: \(error)")
            self?.evaluate("\(callback)(false, 'Token unavailable')")
            self?.loadError = "Could not sign in to \(self?.server.info.name ?? "the server"): \(error.localizedDescription)"
        }
    }

    private func handleRevokeExternalAuth(_ body: [String: Any]) {
        guard let callback = body["callback"] as? String else { return }
        firstly {
            Current.api(for: server)?.tokenManager.revokeToken()
                ?? .init(error: HomeAssistantAPI.APIError.noAPIAvailable)
        }.done { [weak self] _ in
            self?.evaluate("\(callback)(true)")
            Current.api(for: self!.server)?.connection.disconnect()
            self?.loadError = "Logged out. Log in again from the onboarding flow (Settings → Servers)."
        }.catch { error in
            Current.Log.error("revoke failed: \(error)")
        }
    }

    private func handleExternalBus(_ body: [String: Any]) {
        guard let type = body["type"] as? String else { return }
        let id = body["id"]
        let payload = body["payload"] as? [String: Any]

        switch type {
        case "config/get":
            sendExternalBus(["id": id as Any, "type": "result", "success": true, "result": Self.configResult])
        case "connection-status":
            let event = payload?["event"] as? String
            isConnected = event == "connected"
            if event == "connected" {
                isLoading = false
                loadError = nil
            }
        case "frontend/loaded":
            isLoading = false
        case "theme-update":
            evaluate("notifyThemeColors()")
        case "haptic":
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        case "config_screen/show":
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        default:
            Current.Log.verbose("external bus message not handled on Mac: \(type)")
        }
    }

    private func handleThemeColors(_ body: [String: Any]) {
        if let hex = body["app-header-background-color"] as? String
            ?? body["primary-color"] as? String {
            themeColor = NSColor(rgbaString: hex.trimmingCharacters(in: .whitespaces))
        }
    }

    /// What the frontend may offer on a Mac. Features whose native half is iOS-only stay off, so
    /// the frontend falls back to its own web UI for them.
    static var configResult: [String: Any] {
        [
            "hasSettingsScreen": true,
            "hasSidebar": false,
            "canWriteTag": false,
            "canCommissionMatter": false,
            "canShareMatterDeviceToAppleHome": false,
            "hasMatterStatusReport": false,
            "canImportThreadCredentials": false,
            "hasBarCodeScanner": false,
            "canTransferThreadCredentialsToKeychain": false,
            "hasAssist": false,
            "hasAssistSettings": false,
            "hasCameraPlayer": false,
            "webrtc": ["hasCameraMicrophoneStream": false],
            "canSetupImprov": false,
            "downloadFileSupported": false,
            "hasEntityAddTo": false,
            "hasSplashscreen": false,
            "appVersion": "\(AppConstants.version) (\(AppConstants.build)) native macOS",
        ]
    }
}

enum MacFrontendMessage: String, CaseIterable {
    case externalBus
    case updateThemeColors
    case updateThemeVariables
    case getExternalAuth
    case revokeExternalAuth
    case logError
    case frontendRestored
}

extension MacFrontendController: WKScriptMessageHandler {
    nonisolated func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        let name = message.name
        let body = message.body as? [String: Any] ?? [:]
        Task { @MainActor in
            switch MacFrontendMessage(rawValue: name) {
            case .getExternalAuth: handleGetExternalAuth(body)
            case .revokeExternalAuth: handleRevokeExternalAuth(body)
            case .externalBus: handleExternalBus(body)
            case .updateThemeColors: handleThemeColors(body)
            case .logError: Current.Log.error("frontend error: \(body)")
            case .updateThemeVariables, .frontendRestored, .none: break
            }
        }
    }
}

extension MacFrontendController: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @MainActor (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        let result = server.info.connection.evaluate(challenge)
        completionHandler(result.0, result.1)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        // Links off the server open in the default browser.
        if navigationAction.navigationType == .linkActivated,
           let url = navigationAction.request.url,
           let scheme = url.scheme, ["http", "https"].contains(scheme),
           !ServerOriginValidator(server: server).isAllowedOrigin(
               scheme: scheme, host: url.host ?? "", port: url.port ?? 0
           ) {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        fail(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        fail(error)
    }

    private func fail(_ error: Error) {
        let nsError = error as NSError
        guard nsError.code != NSURLErrorCancelled else { return }
        isLoading = false
        loadError = error.localizedDescription
        Current.Log.error("frontend load failed: \(error)")
    }
}

extension MacFrontendController: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            NSWorkspace.shared.open(url)
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor () -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = message
        alert.runModal()
        completionHandler()
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor (Bool) -> Void
    ) {
        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        completionHandler(alert.runModal() == .alertFirstButtonReturn)
    }

    func webView(
        _ webView: WKWebView,
        runOpenPanelWith parameters: WKOpenPanelParameters,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping @MainActor ([URL]?) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = parameters.allowsDirectories
        completionHandler(panel.runModal() == .OK ? panel.urls : nil)
    }

    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping @MainActor (WKPermissionDecision) -> Void
    ) {
        decisionHandler(.prompt)
    }
}
