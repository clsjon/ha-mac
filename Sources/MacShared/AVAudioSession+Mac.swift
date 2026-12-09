#if os(macOS)
import CoreAudio
import Foundation

/// The slice of `AVAudioSession` the shared code reads. A Mac has no app audio session; the route
/// is read from CoreAudio's default output device.
public final class AVAudioSession: NSObject {
    public struct Category: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let ambient = Category(rawValue: "AVAudioSessionCategoryAmbient")
        public static let soloAmbient = Category(rawValue: "AVAudioSessionCategorySoloAmbient")
        public static let playback = Category(rawValue: "AVAudioSessionCategoryPlayback")
        public static let record = Category(rawValue: "AVAudioSessionCategoryRecord")
        public static let playAndRecord = Category(rawValue: "AVAudioSessionCategoryPlayAndRecord")
    }

    public struct Mode: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let `default` = Mode(rawValue: "AVAudioSessionModeDefault")
        public static let voiceChat = Mode(rawValue: "AVAudioSessionModeVoiceChat")
        public static let voicePrompt = Mode(rawValue: "AVAudioSessionModeVoicePrompt")
        public static let spokenAudio = Mode(rawValue: "AVAudioSessionModeSpokenAudio")
        public static let measurement = Mode(rawValue: "AVAudioSessionModeMeasurement")
    }

    public struct Port: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let airPlay = Port(rawValue: "AirPlay")
        public static let bluetoothA2DP = Port(rawValue: "BluetoothA2DPOutput")
        public static let bluetoothHFP = Port(rawValue: "BluetoothHFP")
        public static let bluetoothLE = Port(rawValue: "BluetoothLE")
        public static let builtInMic = Port(rawValue: "MicrophoneBuiltIn")
        public static let builtInReceiver = Port(rawValue: "Receiver")
        public static let builtInSpeaker = Port(rawValue: "Speaker")
        public static let carAudio = Port(rawValue: "CarAudio")
        public static let HDMI = Port(rawValue: "HDMIOutput")
        public static let headphones = Port(rawValue: "Headphones")
        public static let headsetMic = Port(rawValue: "MicrophoneWired")
        public static let lineIn = Port(rawValue: "LineIn")
        public static let lineOut = Port(rawValue: "LineOut")
        public static let usbAudio = Port(rawValue: "USBAudio")
        public static let displayPort = Port(rawValue: "DisplayPort")
        public static let thunderbolt = Port(rawValue: "Thunderbolt")
        public static let virtual = Port(rawValue: "Virtual")
    }

    public struct CategoryOptions: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let mixWithOthers = CategoryOptions(rawValue: 1)
        public static let duckOthers = CategoryOptions(rawValue: 2)
    }

    public struct SetActiveOptions: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let notifyOthersOnDeactivation = SetActiveOptions(rawValue: 1)
    }

    public final class PortDescription: NSObject {
        public let portName: String
        public let portType: Port
        init(portName: String, portType: Port) {
            self.portName = portName
            self.portType = portType
        }
    }

    public final class RouteDescription: NSObject {
        public let outputs: [PortDescription]
        public let inputs: [PortDescription]
        init(outputs: [PortDescription], inputs: [PortDescription]) {
            self.outputs = outputs
            self.inputs = inputs
        }
    }

    public static let routeChangeNotification = Notification.Name("AVAudioSessionRouteChangeNotification")

    private static let shared = AVAudioSession()
    public static func sharedInstance() -> AVAudioSession { shared }

    @objc public dynamic var outputVolume: Float { 1 }

    public var currentRoute: RouteDescription {
        RouteDescription(outputs: Self.defaultOutput().map { [$0] } ?? [], inputs: [])
    }

    public func setCategory(_ category: Category, options: CategoryOptions = []) throws {}
    public func setCategory(_ category: Category, mode: Mode, options: CategoryOptions = []) throws {}
    public func setActive(_ active: Bool, options: SetActiveOptions = []) throws {}

    /// The default output device's name and transport, mapped to the nearest iOS port type.
    private static func defaultOutput() -> PortDescription? {
        var deviceID = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID) == noErr,
              deviceID != kAudioObjectUnknown else {
            return nil
        }

        var name: Unmanaged<CFString>?
        size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        address.mSelector = kAudioObjectPropertyName
        let nameStatus = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &name)
        let portName = nameStatus == noErr ? (name?.takeRetainedValue() as String?) ?? "Output" : "Output"

        var transport: UInt32 = 0
        size = UInt32(MemoryLayout<UInt32>.size)
        address.mSelector = kAudioDevicePropertyTransportType
        AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &transport)

        let port: Port
        switch transport {
        case kAudioDeviceTransportTypeBuiltIn: port = .builtInSpeaker
        case kAudioDeviceTransportTypeBluetooth: port = .bluetoothA2DP
        case kAudioDeviceTransportTypeBluetoothLE: port = .bluetoothLE
        case kAudioDeviceTransportTypeAirPlay: port = .airPlay
        case kAudioDeviceTransportTypeHDMI: port = .HDMI
        case kAudioDeviceTransportTypeDisplayPort: port = .displayPort
        case kAudioDeviceTransportTypeUSB: port = .usbAudio
        case kAudioDeviceTransportTypeThunderbolt: port = .thunderbolt
        case kAudioDeviceTransportTypeVirtual, kAudioDeviceTransportTypeAggregate: port = .virtual
        default: port = .lineOut
        }
        return PortDescription(portName: portName, portType: port)
    }
}
#endif
