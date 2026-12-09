//
//  Shared.h — umbrella header of the native macOS Shared framework (Mac/project.yml).
//
//  Upstream's Sources/Shared/Shared.h imports UIKit, so on iOS every `import Shared` also brings in
//  UIKit, Foundation and UserNotifications, and the app's files rely on that. This is the same for
//  the macosx SDK; the UIKit names come from HAMacUIKit, re-exported in SharedExports+Mac.swift.
//

#import <AppKit/AppKit.h>
#import <UserNotifications/UserNotifications.h>

//! Project version number for Shared.
FOUNDATION_EXPORT double SharedVersionNumber;

//! Project version string for Shared.
FOUNDATION_EXPORT const unsigned char SharedVersionString[];
