import SwiftUI
import WebKit

/// Mac stand-in for upstream's `SafariWebView` (an `SFSafariViewController`, which macOS lacks):
/// the page in a plain web view, for the sheets that show documentation.
struct SafariWebView: View {
    let url: URL

    var body: some View {
        MacWebView(webView: Self.makeWebView(url: url))
            .frame(minWidth: 640, minHeight: 520)
    }

    private static func makeWebView(url: URL) -> WKWebView {
        let webView = WKWebView()
        webView.load(URLRequest(url: url))
        return webView
    }
}
