import SwiftUI

/// Mac versions of upstream's zoom-transition helpers (App/Utilities/View+ZoomTransition.swift):
/// the zoom navigation transition is iOS-only, so presentations use the default one.
extension View {
    func zoomTransitionSource(id: some Hashable, in namespace: Namespace.ID) -> some View {
        self
    }

    func zoomNavigationTransition(sourceID: some Hashable, in namespace: Namespace.ID) -> some View {
        self
    }
}
