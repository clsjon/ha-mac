import PromiseKit
import Shared

/// The bit of upstream's `SceneManager` the onboarding calls when the first server is added. On the
/// Mac the root view switches to the frontend by itself once `Current.servers` changes.
final class MacSceneManager {
    static let shared = MacSceneManager()

    var appCoordinator: Guarantee<MacAppCoordinator> { .value(MacAppCoordinator()) }
}

struct MacAppCoordinator {
    func setup() {}
}

extension AppEnvironment {
    var sceneManager: MacSceneManager { MacSceneManager.shared }
}
