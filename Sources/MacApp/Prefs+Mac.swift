import Foundation
import Shared

/// The app-group defaults, as upstream's AppDelegate.swift declares them for the app module.
let prefs = UserDefaults(suiteName: AppConstants.AppGroupID) ?? .standard
