import Foundation

/// A relaunch is the whole teardown: no session is "disconnected", so no
/// device is opted out of connecting by itself.
@MainActor
enum ModeSwitch {
    private static let showWindowKey = "showWindowOnce"

    static func go(_ mode: AppMode) {
        mode.save()
        relaunch()
    }

    /// The new copy shows its window: a menu bar app would otherwise seem to vanish.
    static func relaunch() {
        UserDefaults.standard.set(true, forKey: showWindowKey)
        PermissionMonitor.relaunch()
    }

    /// True once after a relaunch.
    static func takeShowWindow() -> Bool {
        defer { UserDefaults.standard.removeObject(forKey: showWindowKey) }
        return UserDefaults.standard.bool(forKey: showWindowKey)
    }
}
