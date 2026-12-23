import Foundation

/// The three permissions of page 3, in the order in which a person needs them.
enum OnePermission: CaseIterable {
    case screenRecording, accessibility, localNetwork

    /// The first one a person can do something about. No answer counts as missing.
    static func next(_ answers: [OnePermission: PermissionAnswer]) -> OnePermission? {
        allCases.first { ![.allowed, .unknown].contains(answers[$0] ?? .missing) }
    }
}

enum PermissionAnswer {
    case allowed, missing
    /// macOS does not tell.
    case unknown
    /// Allowed, but only a new process can use it.
    case relaunch
    /// Allowed before and not now.
    case lost
}

enum PermissionKey: String {
    case grant = "grant…", openSettings = "open settings", relaunch, resetEntry = "reset entry"
}

/// What a row says. The name and the way to allow it come from `PermissionPolicy`.
struct PermissionWords {
    let name: String
    let note: String
    let key: PermissionKey?
    var steps: [String] = []
    /// An old entry can be on in the list and still not work. The app cannot see it, so it asks.
    let offersReset: Bool

    /// `tried`: the person came back from macOS and it is still missing.
    init(_ permission: OnePermission, _ answer: PermissionAnswer, tried: Bool = false, os: OperatingSystemVersion, appName: String) {
        let guide: PermissionGuide? = switch permission {
        case .screenRecording: PermissionPolicy.guide(for: .screenRecording, os: os, appName: appName)
        case .accessibility: PermissionPolicy.guide(for: .accessibility, os: os, appName: appName)
        case .localNetwork: nil
        }
        name = guide?.pane.lowercased() ?? "local network"
        offersReset = tried && answer == .missing && permission != .localNetwork
        switch answer {
        case .allowed: (note, key) = ("allowed", nil)
        case .unknown: (note, key) = ("macOS does not tell. it is fine once a receiver shows up.", .openSettings)
        case .relaunch: (note, key) = ("allowed. open the app again to use it.", .relaunch)
        case .lost: (note, key) = ("it was allowed before. macOS still lists an old copy.", .resetEntry)
        case .missing:
            note = switch permission {
            case .screenRecording: "lets OpenDisplay see the picture it sends."
            case .accessibility: "lets touch, Pencil, and a shared mouse and keyboard, work. the picture works without it."
            case .localNetwork: "lets this mac find the other one, and devices on wifi."
            }
            key = guide?.canPrompt == true ? .grant : .openSettings
            if permission == .localNetwork {
                // No link reaches its own list, only the page above it.
                steps = ["choose Local Network.", "turn on \(appName)."]
            } else if key == .openSettings {
                steps = ["press + and add \(appName).", "choose Override System Protections, not Choose Apps.",
                         "read the warning from macOS. it lists all that this permission opens up."]
            }
        }
    }
}
