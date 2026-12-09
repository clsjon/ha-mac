import Shared
import SwiftUI

@main
struct HAMacApp: App {
    var body: some Scene {
        WindowGroup {
            Text(verbatim: "Home Assistant — \(AppConstants.BundleID)")
                .padding()
        }
    }
}
