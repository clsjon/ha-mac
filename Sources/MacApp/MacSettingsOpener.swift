import AppKit

/// Opens the app's Settings window from code that has no SwiftUI `openSettings` action at hand (the
/// frontend's "Companion app" row, the menu-bar item). The private `showSettingsWindow:` action that
/// used to do this is ignored for a SwiftUI `Settings` scene since macOS 14, so this runs the app
/// menu's own "Settings…" item instead, which works with or without a window open.
enum MacSettingsOpener {
    static func open() {
        NSApp.activate()
        guard let appMenu = NSApp.mainMenu?.items.first?.submenu,
              let index = appMenu.items.firstIndex(where: {
                  $0.keyEquivalent == "," && $0.keyEquivalentModifierMask == .command
              }) else { return }
        appMenu.performActionForItem(at: index)
    }
}
