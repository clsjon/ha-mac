#if os(macOS)
import AppKit
import HADesignSystem
import SwiftUI

// The Mac counterparts of Sources/Shared/Common/Extensions/View+HA.swift (UIKit hosting there).

public extension View {
    func embeddedInHostingController() -> NSHostingController<some View> {
        let provider = ViewControllerProvider()
        let hostingAccessingView = environmentObject(provider)
            .toggleStyle(.haStyle)
        let hostingController = NSHostingController(rootView: hostingAccessingView)
        provider.viewController = hostingController
        return hostingController
    }

    func injectingViewControllerProvider() -> some View {
        modifier(InjectViewControllerProvider())
    }
}

public final class ViewControllerProvider: ObservableObject {
    public fileprivate(set) weak var viewController: NSViewController?
}

private struct InjectViewControllerProvider: ViewModifier {
    @StateObject private var provider = ViewControllerProvider()

    func body(content: Content) -> some View {
        content
            .environmentObject(provider)
            .toggleStyle(.haStyle)
            .background(ViewControllerResolver { provider.viewController = $0 })
    }
}

/// Reports the view controller hosting it, so a sibling SwiftUI view can present from it.
private struct ViewControllerResolver: NSViewControllerRepresentable {
    let onResolve: (NSViewController) -> Void

    func makeNSViewController(context: Context) -> ResolverViewController {
        let controller = ResolverViewController()
        controller.onResolve = onResolve
        return controller
    }

    func updateNSViewController(_ nsViewController: ResolverViewController, context: Context) {}
}

private final class ResolverViewController: NSViewController {
    var onResolve: ((NSViewController) -> Void)?

    override func loadView() {
        view = NSView()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        guard let parent else { return }
        onResolve?(parent)
    }
}
#endif
