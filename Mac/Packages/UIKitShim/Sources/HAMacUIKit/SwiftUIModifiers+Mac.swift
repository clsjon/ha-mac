#if os(macOS)
import SwiftUI
import WidgetKit

// iOS-only SwiftUI API the shared views use, as no-ops or nearest Mac equivalents. SwiftUI's own
// declarations exist on macOS but are marked unavailable; Swift ranks those below these.

public enum HAMacNavigationBarTitleDisplayMode {
    case automatic, inline, large
}

public enum HAMacNavigationViewStyle {
    case stack, automatic
}

public enum HAMacKeyboardType {
    case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad, namePhonePad,
         emailAddress, decimalPad, twitter, webSearch, asciiCapableNumberPad
}

public enum HAMacListSectionSpacing {
    case `default`, compact
    case custom(CGFloat)
}

public struct HAMacTextContentType: Equatable {
    let rawValue: String
    public static let URL = HAMacTextContentType(rawValue: "url")
    public static let username = HAMacTextContentType(rawValue: "username")
    public static let password = HAMacTextContentType(rawValue: "password")
    public static let newPassword = HAMacTextContentType(rawValue: "newPassword")
    public static let oneTimeCode = HAMacTextContentType(rawValue: "oneTimeCode")
    public static let emailAddress = HAMacTextContentType(rawValue: "emailAddress")
    public static let name = HAMacTextContentType(rawValue: "name")
}

public enum HAMacTextInputAutocapitalization {
    case never, words, sentences, characters, none, allCharacters
}

public extension View {
    func navigationBarTitleDisplayMode(_ displayMode: HAMacNavigationBarTitleDisplayMode) -> some View { self }
    func navigationViewStyle(_ style: HAMacNavigationViewStyle) -> some View { self }
    func navigationBarHidden(_ hidden: Bool) -> some View { self }
    func statusBarHidden(_ hidden: Bool = true) -> some View { self }
    func statusBar(hidden: Bool) -> some View { self }
    func keyboardType(_ type: HAMacKeyboardType) -> some View { self }
    func textInputAutocapitalization(_ autocapitalization: HAMacTextInputAutocapitalization?) -> some View { self }
    func autocapitalization(_ style: HAMacTextInputAutocapitalization) -> some View { self }
    func persistentSystemOverlays(_ visibility: Visibility) -> some View { self }
    func defersSystemGestures(on edges: Edge.Set) -> some View { self }
    func hoverEffectDisabled(_ disabled: Bool = true) -> some View { self }
    func listSectionSpacing(_ spacing: CGFloat) -> some View { self }
    func listSectionSpacing(_ spacing: HAMacListSectionSpacing) -> some View { self }
    func scrollDismissesKeyboard(_ mode: ScrollDismissesKeyboardMode) -> some View { self }
    func textContentType(_ type: HAMacTextContentType?) -> some View { self }

    /// `fullScreenCover` becomes a sheet on the Mac.
    func fullScreenCover<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(isPresented: isPresented, onDismiss: onDismiss, content: content)
    }

    func fullScreenCover<Item: Identifiable, Content: View>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        sheet(item: item, onDismiss: onDismiss, content: content)
    }
}

public extension ToolbarItemPlacement {
    static var topBarLeading: ToolbarItemPlacement { .navigation }
    static var topBarTrailing: ToolbarItemPlacement { .primaryAction }
    static var navigationBarLeading: ToolbarItemPlacement { .navigation }
    static var navigationBarTrailing: ToolbarItemPlacement { .primaryAction }
    static var bottomBar: ToolbarItemPlacement { .automatic }
}

public extension ToolbarPlacement {
    static var navigationBar: ToolbarPlacement { .windowToolbar }
    static var tabBar: ToolbarPlacement { .windowToolbar }
}

public extension WidgetFamily {
    // Lock-screen families don't exist on macOS; previews and layout switches fall back to small.
    static var accessoryRectangular: WidgetFamily { .systemSmall }
    static var accessoryCircular: WidgetFamily { .systemSmall }
    static var accessoryInline: WidgetFamily { .systemSmall }
}
#endif
