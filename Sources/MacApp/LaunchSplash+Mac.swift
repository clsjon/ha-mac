import SwiftUI

extension View {
    /// The Mac app has no launch splash to morph into the welcome logo (upstream:
    /// Container/LaunchSplash/LaunchSplashLogoAnchorModifier.swift).
    func launchSplashLogoAnchor() -> some View {
        self
    }
}
