#if os(macOS)
// As upstream's Shared.h does for UIKit on iOS: clients of `Shared` see the UIKit stand-ins.
@_exported import HAMacUIKit
#endif
