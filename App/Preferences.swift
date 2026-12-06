import Foundation
import ServiceManagement

/// Persists user preferences and manages Launch at Login registration.
final class Preferences {
    static let shared = Preferences()

    private enum Key {
        static let selectInFinderAfterCreate = "selectInFinderAfterCreate"
        static let openFileAfterCreate = "openFileAfterCreate"
        static let hasShownInitialOnboarding = "hasShownInitialOnboarding"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.selectInFinderAfterCreate: true,
            Key.openFileAfterCreate: false,
            Key.hasShownInitialOnboarding: false
        ])
    }

    var selectInFinderAfterCreate: Bool {
        get { defaults.bool(forKey: Key.selectInFinderAfterCreate) }
        set { defaults.set(newValue, forKey: Key.selectInFinderAfterCreate) }
    }

    var openFileAfterCreate: Bool {
        get { defaults.bool(forKey: Key.openFileAfterCreate) }
        set { defaults.set(newValue, forKey: Key.openFileAfterCreate) }
    }

    var hasShownInitialOnboarding: Bool {
        get { defaults.bool(forKey: Key.hasShownInitialOnboarding) }
        set { defaults.set(newValue, forKey: Key.hasShownInitialOnboarding) }
    }

    var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
