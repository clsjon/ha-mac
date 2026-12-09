#if DEBUG
import AppKit
import WebKit

/// Debug builds only: with `HA_MAC_SNAPSHOT=/path/prefix` in the environment, the app writes a PNG of
/// its key window every few seconds (`prefix-1.png`, …), web content included. Lets a build be
/// checked over SSH, where `screencapture` has no display access. `cacheDisplay` forces SwiftUI
/// renders mid-update, so the log fills with "Publishing changes from within view updates"
/// warnings while this runs; without it there are none.
enum MacDebugSnapshot {
    static func startIfRequested() {
        guard let prefix = ProcessInfo.processInfo.environment["HA_MAC_SNAPSHOT"] else { return }
        NSLog("HA_MAC_SNAPSHOT: writing window snapshots to \(prefix)-N.png")
        let interval = Double(ProcessInfo.processInfo.environment["HA_MAC_SNAPSHOT_INTERVAL"] ?? "") ?? 5
        var count = 0
        Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { timer in
            count += 1
            capture(to: "\(prefix)-\(count).png")
            if count >= 12 { timer.invalidate() }
        }
    }

    private static func capture(to path: String) {
        let info = NSApp.windows.map {
            "\(type(of: $0)) visible=\($0.isVisible) onScreen=\($0.occlusionState.contains(.visible)) frame=\($0.frame) title=\($0.title)"
        }.joined(separator: "\n")
        try? (info + "\n").write(toFile: path + ".txt", atomically: true, encoding: .utf8)
        guard let window = NSApp.windows.first(where: { $0.contentView != nil && $0.frame.width > 100 }),
              let content = window.contentView else { return }
        guard let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) else { return }
        content.cacheDisplay(in: content.bounds, to: rep)
        let base = NSImage(size: content.bounds.size)
        base.addRepresentation(rep)

        // WKWebView content does not draw through cacheDisplay; overlay its own snapshot.
        let webViews = allSubviews(of: content).compactMap { $0 as? WKWebView }
        guard let webView = webViews.first(where: { !$0.isHidden && $0.alphaValue > 0 }) else {
            write(base, to: path)
            return
        }
        webView.takeSnapshot(with: nil) { image, _ in
            guard let image else { write(base, to: path); return }
            let frame = webView.convert(webView.bounds, to: content)
            let composed = NSImage(size: content.bounds.size, flipped: false) { _ in
                base.draw(in: content.bounds)
                let y = content.isFlipped ? content.bounds.height - frame.maxY : frame.minY
                image.draw(in: CGRect(x: frame.minX, y: y, width: frame.width, height: frame.height))
                return true
            }
            write(composed, to: path)
        }
    }

    private static func allSubviews(of view: NSView) -> [NSView] {
        view.subviews + view.subviews.flatMap(allSubviews(of:))
    }

    private static func write(_ image: NSImage, to path: String) {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return }
        try? png.write(to: URL(fileURLWithPath: path))
    }
}
#endif
