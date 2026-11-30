import Foundation

/// Device-local preferences. Kept deliberately small; the full key-remapping
/// model can be layered on once the input map from the decompiled project lands.
final class FBSettings {
    static let shared = FBSettings()

    private let defaults = UserDefaults.standard
    private enum Key {
        static let showOverlay = "fb3.showOverlay"
        static let flagMode = "fb3.flagMode"
        static let audioEnabled = "fb3.audioEnabled"
    }

    var showOverlay: Bool {
        get { defaults.object(forKey: Key.showOverlay) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.showOverlay) }
    }

    var flagMode: Bool {
        get { defaults.object(forKey: Key.flagMode) as? Bool ?? false }
        set { defaults.set(newValue, forKey: Key.flagMode) }
    }

    var audioEnabled: Bool {
        get { defaults.object(forKey: Key.audioEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.audioEnabled) }
    }
}
