#if os(macOS)
import AVFoundation
import SwiftUI

/// Native macOS build: no barcode scanning from the camera yet (the iOS version is a UIKit view);
/// `HAQRScanner` shows this where the viewfinder would be, next to its manual-entry fallback.
public struct HACameraPreview: View {
    public init(
        types: [AVMetadataObject.ObjectType] = [.qr],
        onScan: @escaping (String) -> Void
    ) {}

    public var body: some View {
        ContentUnavailableView("Camera scanning isn't available on Mac", systemImage: "qrcode.viewfinder")
    }
}

#Preview {
    HACameraPreview { _ in }
}
#endif
