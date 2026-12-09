#if os(macOS)
import Foundation
import Security

/// Where the native Mac app keeps the data upstream puts in the app-group container (database,
/// logs, shared defaults).
///
/// A signed build has the app-group entitlement and uses the group container like iOS. An ad-hoc
/// build (Mac/build.sh ADHOC=1) has none, and since macOS 15 merely touching
/// `~/Library/Group Containers/<group>` then blocks on a "wants to access data from other apps"
/// consent dialog. Such builds use `~/Library/Application Support/<bundle id>` instead.
public enum MacAppGroup {
    /// The Team-ID-prefixed group from Info.plist (`HAAppGroupID`).
    public static let declaredGroupID = Bundle.main.object(forInfoDictionaryKey: "HAAppGroupID") as? String

    public static let isEntitled: Bool = {
        guard let declaredGroupID,
              let task = SecTaskCreateFromSelf(nil),
              let value = SecTaskCopyValueForEntitlement(task, "com.apple.security.application-groups" as CFString, nil),
              let groups = value as? [String] else {
            return false
        }
        return groups.contains(declaredGroupID)
    }()

    /// What `AppConstants.AppGroupID` answers: the group when entitled, else a private defaults
    /// suite name (UserDefaults refuses the bundle identifier itself as a suite).
    public static var groupID: String? {
        if isEntitled { return declaredGroupID }
        return Bundle.main.bundleIdentifier.map { "\($0).shared" }
    }

    public static var containerURL: URL? {
        if isEntitled {
            return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppConstants.AppGroupID)
        }
        guard let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = support.appendingPathComponent(Bundle.main.bundleIdentifier ?? "HomeAssistantMac", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

}
#endif
