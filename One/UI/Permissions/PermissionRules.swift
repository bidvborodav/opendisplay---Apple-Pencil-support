import Foundation

/// The three permissions of page 3, in the order in which people meet them.
enum OnePermission: CaseIterable {
    case localNetwork, screenRecording, accessibility

    /// The picture works without it.
    var isOptional: Bool { self == .accessibility }

    /// What it is for.
    var does: String {
        switch self {
        case .localNetwork: "lets this mac find the other one, and devices on wifi."
        case .screenRecording: "lets OpenDisplay see the picture it sends."
        case .accessibility: "lets touch and Pencil work, and lets your mouse cross to another mac."
        }
    }

    /// The first one a person can do something about. No answer counts as missing.
    static func next(_ answers: [OnePermission: PermissionAnswer]) -> OnePermission? {
        allCases.first { ![.allowed, .unknown].contains(answers[$0] ?? .missing) }
    }
}

/// Only what the app knows. Why something is off is known for screen recording alone.
enum PermissionAnswer {
    case allowed
    /// Not there, and macOS can still ask.
    case missing
    /// The person has to turn it on in System Settings.
    case off
    /// macOS does not tell.
    case unknown
    /// Allowed, but only a new process can use it.
    case relaunch
}

extension PermissionAnswer {
    /// How a card draws it: in colour, dashed, or a plain outline.
    enum Look { case on, off, unknown }

    var look: Look {
        switch self {
        case .allowed: .on
        case .missing, .off, .relaunch: .off
        case .unknown: .unknown
        }
    }

    /// The drawing in words, for VoiceOver.
    var spoken: String {
        switch self {
        case .allowed: "allowed"
        case .missing, .off: "off"
        case .relaunch: "allowed after a reopen"
        case .unknown: "macOS does not say if it is allowed"
        }
    }

    /// `asked`: the app asked before. It decides only when macOS did not say why.
    init(screen state: PermissionState, check: ScreenRecordingCheck, asked: Bool) {
        self = switch (state, check) {
        case (.granted, _): .allowed
        case (.needsRelaunch, _): .relaunch
        case (_, .off): .off
        case (_, .neverAsked): .missing
        default: asked || state == .lost ? .off : .missing
        }
    }

    init(accessibility state: PermissionState) {
        self = state == .granted ? .allowed : .off
    }

    /// macOS does not answer for the local network, but a receiver in sight does.
    init(foundReceiver: Bool, networkDenied: Bool) {
        self = foundReceiver ? .allowed : networkDenied ? .missing : .unknown
    }
}

/// What a press on a device needs first. The answer is the one for screen recording.
enum PressStep {
    case connect, ask, openSettings, reopen, reset

    /// `tried`: macOS asked in this run and still does not know the app.
    init(_ answer: PermissionAnswer, tried: Bool) {
        self = switch answer {
        case .allowed, .unknown: .connect
        case .missing: tried ? .reset : .ask
        case .off: .openSettings
        case .relaunch: .reopen
        }
    }
}

enum PermissionKey: String {
    case openSettings = "open settings…", reopen, resetEntry = "reset entry"
}

/// What a card or a row says. The name comes from `PermissionPolicy`.
struct PermissionWords {
    let name: String
    /// What it is for, or what is wrong.
    let note: String
    let key: PermissionKey?
    var steps: [String] = []
    /// The line with the extra key "reset entry". An old entry of accessibility can be on in the list and still not
    /// work, and the app cannot see it. So it asks, and only after a try.
    let reset: String?

    /// `tried`: the person came back from macOS and nothing changed.
    /// `why`: a reason that fits another page.
    init(_ permission: OnePermission, _ answer: PermissionAnswer, why: String? = nil, tried: Bool = false,
         os: OperatingSystemVersion, appName: String) {
        let guide: PermissionGuide? = switch permission {
        case .localNetwork: nil
        case .screenRecording: PermissionPolicy.guide(for: .screenRecording, os: os, appName: appName)
        case .accessibility: PermissionPolicy.guide(for: .accessibility, os: os, appName: appName)
        }
        name = guide?.pane.lowercased() ?? "local network"
        if permission == .screenRecording, answer == .missing, tried {
            // macOS asked and still has no answer for this app: the entry in the list belongs to a copy with
            // another signature. It can be on there, so the list would mislead.
            note = "macOS does not recognise this copy of OpenDisplay. reset, then allow it again."
            (key, reset) = (.resetEntry, nil)
            return
        }
        reset = permission == .accessibility && answer == .off && tried
            ? "still not working? reset removes the old entry, then you allow it again." : nil
        key = switch answer {
        case .allowed: nil
        case .relaunch: .reopen
        case .missing, .off, .unknown: .openSettings
        }
        note = switch answer {
        case .relaunch: "allowed. reopen OpenDisplay to use it."
        case .allowed: why ?? permission.does
        case _ where permission.isOptional && why == nil: permission.does + " it is optional, and the picture works without it."
        default: why ?? permission.does
        }
        guard [.missing, .off].contains(answer) else { return }
        let list = "turn on \(appName) in the list."
        steps = switch permission {
        // No link reaches its own list, only the page above it.
        case .localNetwork: ["choose Local Network.", "turn on \(appName)."]
        case .screenRecording: [list, "come back and press reopen."]
        case .accessibility where guide?.canPrompt == true: [list]
        case .accessibility: ["press + and choose \(appName).", "choose Override System Protections, not Choose Apps.",
                              "read the warning from macOS. it lists all that this permission opens up."]
        }
    }
}
