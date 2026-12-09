#if os(macOS)
import Foundation

// WatchConnectivity is not in the macOS SDK: a Mac never pairs with an Apple Watch. These stand-ins
// let upstream's connectivity layer compile; `WCSession.isSupported()` is false, so
// `WatchConnectivityManager` never creates a session and every Watch path stays idle.

public let WCErrorDomain = "WCErrorDomain"

public struct WCError: Error {
    public enum Code: Int {
        case genericError = 7001, sessionNotSupported, sessionMissingDelegate, sessionNotActivated,
             deviceNotPaired, watchAppNotInstalled, notReachable, invalidParameter, payloadTooLarge,
             payloadUnsupportedTypes, messageReplyFailed, messageReplyTimedOut, fileAccessDenied,
             deliveryFailed, insufficientSpace, sessionInactive, transferTimedOut,
             companionAppNotInstalled, watchOnlyApp
    }

    public let code: Code
    public init(_ code: Code) { self.code = code }

    public static var notReachable: Code { .notReachable }
}

@objc public enum WCSessionActivationState: Int {
    case notActivated, inactive, activated
}

public final class WCSessionFile: NSObject {
    public let fileURL: URL
    public let metadata: [String: Any]?
    init(fileURL: URL, metadata: [String: Any]?) {
        self.fileURL = fileURL
        self.metadata = metadata
    }
}

public final class WCSessionFileTransfer: NSObject {
    public let file: WCSessionFile
    public var isTransferring: Bool { false }
    init(file: WCSessionFile) { self.file = file }
    public func cancel() {}
}

public final class WCSessionUserInfoTransfer: NSObject {
    public let userInfo: [String: Any]
    public var isCurrentComplicationInfo: Bool { false }
    public var isTransferring: Bool { false }
    init(userInfo: [String: Any]) { self.userInfo = userInfo }
    public func cancel() {}
}

public protocol WCSessionDelegate: NSObjectProtocol {
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?)
    func sessionDidBecomeInactive(_ session: WCSession)
    func sessionDidDeactivate(_ session: WCSession)
}

public final class WCSession: NSObject {
    public static let `default` = WCSession()
    public static func isSupported() -> Bool { false }

    public weak var delegate: WCSessionDelegate?
    public var activationState: WCSessionActivationState { .notActivated }
    public var isReachable: Bool { false }
    public var hasContentPending: Bool { false }
    public var applicationContext: [String: Any] { [:] }
    public var receivedApplicationContext: [String: Any] { [:] }
    public var outstandingUserInfoTransfers: [WCSessionUserInfoTransfer] { [] }
    public var outstandingFileTransfers: [WCSessionFileTransfer] { [] }
    public var isPaired: Bool { false }
    public var isWatchAppInstalled: Bool { false }
    public var isComplicationEnabled: Bool { false }
    public var remainingComplicationUserInfoTransfers: Int { 0 }
    public var watchDirectoryURL: URL? { nil }

    public func activate() {}

    public func sendMessage(
        _ message: [String: Any],
        replyHandler: (([String: Any]) -> Void)?,
        errorHandler: ((Error) -> Void)? = nil
    ) {
        errorHandler?(NSError(domain: WCErrorDomain, code: WCError.Code.sessionNotSupported.rawValue))
    }

    public func updateApplicationContext(_ applicationContext: [String: Any]) throws {
        throw NSError(domain: WCErrorDomain, code: WCError.Code.sessionNotSupported.rawValue)
    }

    @discardableResult
    public func transferUserInfo(_ userInfo: [String: Any] = [:]) -> WCSessionUserInfoTransfer {
        WCSessionUserInfoTransfer(userInfo: userInfo)
    }

    @discardableResult
    public func transferCurrentComplicationUserInfo(_ userInfo: [String: Any] = [:]) -> WCSessionUserInfoTransfer {
        WCSessionUserInfoTransfer(userInfo: userInfo)
    }

    @discardableResult
    public func transferFile(_ file: URL, metadata: [String: Any]?) -> WCSessionFileTransfer {
        WCSessionFileTransfer(file: WCSessionFile(fileURL: file, metadata: metadata))
    }
}
#endif
