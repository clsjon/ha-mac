# Native macOS Home Assistant client — analysis

Fork of `home-assistant/iOS` (upstream `fc2ccde0e`, 2026-12-09) at `github.com/clsjon/ha-mac`.
Goal: a real macOS app (SDK `macosx`, AppKit + SwiftUI) instead of today's Mac Catalyst build of the iPad app.
This file is the survey of what has to change; nothing in the code has been changed yet.

## 1. How the Mac app is built today

- **One app, three platforms.** `App` is the iOS app with `SUPPORTS_MACCATALYST = YES` and
  `TARGETED_DEVICE_FAMILY = 1,2,6` (6 = Mac, "Optimize for Mac", so there's no 77 % iPad scaling).
  `SDKROOT = iphoneos` is the default in `Configuration/HomeAssistant.xcconfig`.
- **AppKit lives in a plug-in.** Catalyst can't call AppKit, so `Sources/MacBridge` (9 files, ~950 lines,
  `SDKROOT = macosx`) is built as `MacBridge.bundle` and loaded at run time through the `@objc` protocol
  `Sources/Shared/Environment/MacBridgeProtocol.swift`. It provides:
  - the menu-bar `NSStatusItem`
  - the Dock/menu-bar activation policy and the login item
  - device name, screens, frontmost app, Wi-Fi SSID/BSSID (CoreWLAN + SCDynamicStore)
  - the update relauncher
  - swizzles of the app delegate (terminate, reopen)
- **Launch at login** uses a separate helper app, `Sources/Launcher`, through the deprecated `SMLoginItemSetEnabled`.
- **Size of the Mac-specific code.** It is spread over 219 `#if targetEnvironment(macCatalyst)` and
  about 150 `Current.isCatalyst` checks.

| Layer | Swift files | Native-macOS status |
|---|---|---|
| `Sources/App` | 713 | 233 touch UIKit; ~300 use iOS-only SwiftUI modifiers |
| `Sources/Shared` (framework) | 455 | 34 break unguarded (UIKit, CoreMotion, WatchConnectivity) |
| `HAModels`, `HANetworking`, `WebhookCrypto`, `SharedPush` | ~70 | No UIKit — need `.macOS(...)` in `Package.swift` only |
| `HADesignSystem` / `HAIconic` / `HAUtilities` | 290 / 10 / 3 | 11 / 4 / 1 files UIKit-bound (colours, icon drawing, haptics) |
| Extensions | 252 | Widgets, App Intents, Notification Service/Content, Share and Intents exist on macOS; PushProvider and Matter do not |

**Third-party packages: no blocker.**
- These support macOS: HAKit, GRDB 7, Alamofire, PromiseKit, KeychainAccess, ObjectMapper, XCGLogger, swift-sodium, SFSafeSymbols, ZIPFoundation.
- Only App uses the iOS-bound or doubtful ones: `improv-wifi/sdk-iOS`, WebRTC, CallbackURLKit, Firebase.

## 2. Where the work is

### 2.1 The web view (the heart of the app)

- **Where it lives.** `Sources/App/Frontend/WebView/WebViewController/` is 24 files and ~4,200 lines.
  `WebViewController` is a `UIViewController`, hosted by `FrontendView: UIViewControllerRepresentable`.
- **What ports almost unchanged** (it's WKWebView code, not UIKit code):
  - URL loading, the navigation/UI delegates
  - re-auth, server and client certificates
  - retirement ("stop the frontend when its window closes")
  - window title, settings JS injection, `SafeScriptMessageHandler`, `ServerOriginValidator`
  - the clipboard handler (`UIPasteboard` → `NSPasteboard`)
  - the external-bus dispatcher: `Frontend/ExternalMessageBus/`, 13 files, `getExternalAuth`/`revokeExternalAuth`, `externalBus`, theme messages
- **What has to be rewritten:**
  - the view-controller shell and its constraints
  - the status-bar strip (`StatusBarButtonsConfigurator`)
  - gestures and haptics
  - `UIAlertController` (527 lines in `+Alerts`) → `NSAlert`/SwiftUI alerts
  - `UIActivityViewController` → `NSSharingServicePicker`
  - `UIKeyCommand` → SwiftUI `Commands`
- **Page zoom.** Today it is set through the private KVC key `viewScale`. On macOS, use `WKWebView.pageZoom`
  (or `magnification`).
- **A side note on the fuzzy Homelab panel (commits 398a65f..682ac51 in `homelab`).** `viewScale` scales the
  content without resizing the viewport. That is a plausible cause of WebKit compositing layers (sticky or
  scrolling elements, `backdrop-filter`) being rasterised at the wrong scale. It's worth checking whether the
  HA Mac app's page zoom is set to anything other than 100 %. A native app wouldn't use `viewScale` at all.

### 2.2 App shell, windows, menus

- **What exists today.**
  - `HAApp.swift` is already a SwiftUI `App` with 5 `WindowGroup`s: main, Settings, About, Assist, Onboarding.
  - The UIKit parts around it are the `AppDelegate` (551 lines, APNs, intents, scene configuration),
    `SceneManager`/`WindowScenesManager` (`UIApplication.requestSceneSessionActivation`,
    `UIWindowScene` geometry) and `MenuManager` (`UIMenuBuilder` plus the status-item glue).
- **Natively:**
  - `@NSApplicationDelegateAdaptor` with ordinary `NSApplicationDelegate` methods, so no swizzling
  - `openWindow(id:)` instead of scene activation
  - SwiftUI `Commands` for Reload/Find/Entities: the existing `MainWindowGroupCommands.swift` is already SwiftUI
  - `MenuBarExtra` or `NSStatusItem` for the menu-bar item
  - `SMAppService.mainApp` for launch at login, so the `Launcher` target goes
  - `MacWebViewTitleBar.swift` (602 lines, already a real `NSToolbar`) attaches to the `NSWindow` directly
  - MacBridge stops being a plug-in: its code moves into the app, and the protocol collapses to direct calls

### 2.3 SwiftUI views (settings, onboarding, Assist)

About 480 App files have no UIKit symbol, but "no UIKit" doesn't mean "compiles on macOS".

| iOS-only modifier | Files using it |
|---|---|
| `navigationBarTitleDisplayMode` | 69 |
| `navigationViewStyle(.stack)` | 54 |
| `topBar*`/`navigationBar*` toolbar placements | 47 |
| `presentationDetents` | 17 |
| `keyboardType` / `textInputAutocapitalization` | ~17 |
| `fullScreenCover` | 6 |
| `statusBarHidden` | 7 |
| `UIViewRepresentable` wrappers | 20 |

Most of these fit one small file of no-op `View` extensions for macOS. The `UIViewRepresentable` wrappers
need real AppKit versions or exclusion.

### 2.4 Shared framework

**34 files break.**
- **~13 need only a shim:** a `PlatformColor`/`PlatformImage` typealias (the pattern already exists in
  `Assets/Assets.swift` and `Color+Codable.swift`), or deleting an unused `import UIKit`.
- **~15 need real porting:**
  - `UIApplication` use in `HAAPI`, `SettingsStore`, `AppDatabaseUpdater`, `PanelsUpdater`,
    `CLLocationManager+AuthorizationProbe`, `AppTriggerSource`
  - `UIImage+Icons` drawing
  - `Style`, `AppConstants`
- **~6 just leave the target:** the Watch/CarPlay files, plus the CoreMotion sensors (Activity, Pedometer,
  Barometer) and WatchConnectivity.

The watch build already leaves whole folders and single files out with exception lists in `project.pbxproj`,
and a Mac target can do the same. One catch: watchOS has `UIColor`/`UIImage`, so the many
`#if !os(watchOS)` guards don't protect a macOS build.

`Current.isCatalyst` (`Environment.swift:627`) should become `isMac` = Catalyst **or** macOS. It also feeds
`HANetworkingEnvironment.isCatalyst`, which picks the internal URL.

There are 38 guards in 17 files that switch Mac code on with `targetEnvironment(macCatalyst)`. Each needs
`|| os(macOS)`.

### 2.5 Platform services

- **Push notifications.** Remote push goes through HA's relay (`mobile-apps.home-assistant.io`, Firebase/APNs).
  It only works for the official bundle ID signed by HA's team, so **a self-signed native build gets no
  remote push**.
  - The Catalyst app already uses the in-process websocket "local push" instead
    (`NotificationManagerLocalPushInterfaceDirect`, `Shared/Notifications/LocalPush/`). It works unchanged
    on macOS while the app runs, and the app normally runs all the time as a menu-bar item.
  - Notification actions, attachments and the Notification Service/Content extensions exist on macOS. The
    camera, HLS and map content views are UIKit and would need rewriting.
- **Sensors.** These already exist for Mac and move from MacBridge to direct AppKit/SystemConfiguration calls:
  - active/idle/locked/screensaver
  - displays
  - frontmost app
  - SSID/BSSID/connection type
  - camera/microphone in use (CoreMediaIO/CoreAudio, already direct)
  - battery (IOKit)
  - storage, audio output, last update, app version
- **Location.** CoreLocation exists on macOS. Region monitoring is unreliable there, and the code already
  allows for that on Catalyst.
- **Storage.** GRDB lives in the App Group container `group.<bundle id>`.
  - A native app with its own bundle ID simply starts fresh, so no migration is needed.
  - The App Group must be provisioned (macOS 15+) or use the `<TeamID>.` prefix.
  - `KeychainAccess` without an access group uses the file-based keychain on macOS. That's fine for a fresh
    install.
- **Widgets and App Intents.** Both are supported on macOS 14+ (Controls on macOS 26). The app's
  `AppIntents` folder is already compiled into both App and Widgets. Live Activities are already excluded on
  Mac.

### 2.6 Drop on the Mac

- Watch app and complications, CarPlay
- Matter, Thread credentials, NFC
- Live Activities, HealthKit, CoreMotion sensors, FlightGreetings
- Kiosk mode, the barcode scanner
- PushProvider (NEAppPushProvider)
- Improv: possible later, since CoreBluetooth exists on macOS, but its package is iOS-only

The Catalyst build already hides most of these. Cameras/WebRTC are already off on Catalyst, so add them later
if wanted.

## 3. Ways to do it

### A. Port the whole app to macOS in place

Add a `macosx` SDK to App, Shared and the extensions, and fix every error.
- **Cost:** touches 300+ upstream files.
- **Upstream merges:** the fork diverges from a repo that merges several PRs a day, so every `git pull upstream`
  becomes a conflict session. Not sustainable for one person.

### B. Separate native target that reuses the portable layers — **recommended**

New target `MacApp` with its own sources in `Sources/MacApp/`. It reuses as-is:
- HAKit, `HANetworking`, `HAModels`, GRDB storage
- the webhook/registration/sensor code from `Shared`
- the external-bus logic

It writes a thin native shell:
- `NSWindow` + `WKWebView`
- onboarding (server URL + `ASWebAuthenticationSession`, as the iOS onboarding does)
- `MenuBarExtra`, `Commands`, `SMAppService`
- local-push notifications

**How Shared is compiled.** A new `Shared-macOS` framework target includes Shared with file exceptions
(the watch-target technique) plus a small `Platform.swift` shim. Upstream files change only where a guard
needs `|| os(macOS)`. Those edits are small, mechanical and rarely conflict. The Catalyst app keeps
building, so upstream merges stay routine.

### C. Patch the Catalyst app instead

Fix specific pain points, e.g. the fuzzy layer rendering: drop `viewScale`, use `pageZoom`.
- **Pros:** smallest effort.
- **Cons:** it stays an iPad app on the Mac.

## 4. Plan for option B

| Phase | Content | Size |
|---|---|---|
| 0 | `.macOS(.v15)` in the local `Package.swift` manifests; `Shared-macOS` framework target with exceptions + `Platform.swift` (`PlatformColor`/`PlatformImage`, no-op iOS modifiers); `isMac`; macOS entitlements (sandbox, network client, location, camera/mic, app group `<Team>.…`) | days |
| 1 | `Sources/MacApp`: SwiftUI `App`, window with `WKWebView` (NSViewRepresentable), external auth + core bus messages (`config/get`, connection status, theme, `navigate`), server list + onboarding, multiple servers, Reload/Find/zoom | 1–2 weeks |
| 2 | Mac shell: `MenuBarExtra` (status item + template title), Dock/menu-bar visibility, launch at login via `SMAppService`, Entities menu (`MainWindowGroupCommands`), `NSToolbar` server picker | ~1 week |
| 3 | `mobile_app` registration + Mac sensors (direct AppKit, ex-MacBridge), local-push notifications with actions, location | 1–2 weeks |
| 4 | Widgets (macOS 14+), App Intents / Shortcuts / Spotlight, Assist (no `AVAudioSession` on macOS) | later |

**Build and signing.**
- Build on m1mini (Xcode 27.2, macOS 26.6: meets the repo's Xcode 27 requirement) with the same team as the
  homelab board app (`5SH484XF4J`).
- Use its own bundle ID (e.g. `me.johansson.HomeAssistantMac`). HA sees it as a new mobile-app device, next
  to the official one.
- Developer ID signing for personal use; no App Store.

## 5. Decisions before code

1. Option B (separate native target in this fork) vs A or C.
2. Minimum macOS: 15 (as the board app) keeps app groups and modern SwiftUI simple.
3. Bundle ID / app name, and whether it replaces or runs alongside the official HA Mac app.
4. Feature scope for v1: phases 0–3 above (web UI, menu bar, sensors, local-push notifications)?

## Fork housekeeping

- **Remotes:** `origin` = `clsjon/ha-mac`, `upstream` = `home-assistant/iOS`. Keep `main` equal to upstream
  and work on `native-mac`.
- **GitHub Actions are off on the fork.** Upstream's workflows need HA's signing secrets and bill macOS minutes.
- **Upstream PRs:** upstream's AI policy (`AI_POLICY.md`) forbids autonomous PRs/issues. Nothing goes upstream
  without Claes.
