import Foundation

enum AppMode: String, CaseIterable {
    case transmitter, receiver

    private static let key = "appMode"

    static func stored(in defaults: UserDefaults = .standard) -> AppMode? {
        defaults.string(forKey: key).flatMap(AppMode.init)
    }

    func save(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.key)
    }

    /// Switching ends a running picture, so it asks first.
    func asksBeforeSwitching(to other: AppMode, busy: Bool) -> Bool {
        self != other && busy
    }

    /// What a switch to this mode ends.
    var switchWarning: String {
        switch self {
        case .transmitter: "switching to transmitter ends the picture on this mac."
        case .receiver: "switching to receiver ends every picture this mac sends. your windows move back here."
        }
    }
}
