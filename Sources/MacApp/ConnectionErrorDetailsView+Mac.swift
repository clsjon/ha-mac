import Shared
import SwiftUI

/// Mac stand-in for upstream's `ConnectionErrorDetailsView` (which pulls in the iOS connectivity
/// checker and share sheet): the error and its details, selectable for copying.
struct ConnectionErrorDetailsView: View {
    let server: Server?
    let error: Error

    init(server: Server?, error: Error, showSettingsEntry: Bool = true, expandMoreDetails: Bool = false) {
        self.server = server
        self.error = error
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                    .font(.headline)
                if let server {
                    Text(server.info.name)
                        .foregroundStyle(.secondary)
                }
                Text(String(describing: error))
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
