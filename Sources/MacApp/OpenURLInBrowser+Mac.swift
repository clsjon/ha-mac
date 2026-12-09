import AppKit
import Shared

/// Mac counterpart of upstream's `openURLInBrowser(_:_:)` (Utilities/Utils.swift): the default
/// browser, whatever the in-app browser preference says (there is no SFSafariViewController).
func openURLInBrowser(_ urlToOpen: URL, _ sender: NSViewController?) {
    NSWorkspace.shared.open(urlToOpen)
}
