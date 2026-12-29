import Foundation

/// The privacy permissions the Mac apps ask for.
enum PermissionKind: String {
    case screenRecording, accessibility

    /// Anchor of the pane in Privacy & Security. From macOS 27.3
    /// `Privacy_Accessibility` opens System & App Protection Override.
    var anchor: String {
        self == .screenRecording ? "Privacy_ScreenCapture" : "Privacy_Accessibility"
    }
}

enum PermissionState {
    case granted, missing
    /// Allowed, but this process started before the grant and can't see it.
    case needsRelaunch
    /// Granted before and not now, e.g. macOS no longer matches the old entry.
    case lost
}

/// What a fresh process says about screen recording. The raw value is its exit code.
enum ScreenRecordingCheck: Int32 {
    case on = 0, off, neverAsked
    /// Not on. macOS did not say why.
    case unclear
}

/// How to get one permission on one macOS version.
struct PermissionGuide {
    /// The pane's name in Privacy & Security.
    let pane: String
    /// Whether macOS shows its own permission dialog on request.
    let canPrompt: Bool
    let steps: String
}

enum PermissionPolicy {
    /// What a UI test was started with holds for the copy that a relaunch opens: it must not connect to a device either.
    static func keptArguments(given: [String: Any]) -> [String] {
        ["autostart", "testPort"].flatMap { key in given[key].map { ["-\(key)", "\($0)"] } ?? [] }
    }

    /// Screen recording, while this process still reads yes. It keeps reading yes after the permission was taken away,
    /// and macOS refuses every new picture. `wasOff`: a fresh process said so before, so this one has to reopen.
    static func state(fresh check: ScreenRecordingCheck, wasOff: Bool) -> PermissionState {
        check != .on ? .lost : wasOff ? .needsRelaunch : .granted
    }

    static func state(granted: Bool, liveGranted: Bool = false,
                      wasGranted: Bool) -> PermissionState {
        granted ? .granted : liveGranted ? .needsRelaunch : wasGranted ? .lost : .missing
    }

    static func guide(for kind: PermissionKind, os: OperatingSystemVersion,
                      appName: String) -> PermissionGuide {
        // macOS 27.3 split Accessibility.
        let split = (os.majorVersion, os.minorVersion) >= (27, 3)
        let pane: String
        switch kind {
        case .screenRecording:
            pane = os.majorVersion >= 15 ? "Screen & System Audio Recording" : "Screen Recording"
        case .accessibility:
            pane = split ? "System & App Protection Override"
                : os.majorVersion >= 27 ? "Device Control and Data Access" : "Accessibility"
        }
        // On 27.4 the Accessibility dialog is refused; Screen Recording still asks.
        let canPrompt = kind == .screenRecording || !split
        // "Choose Apps" grants control of named apps only, which is not
        // enough to post input anywhere on a display.
        let steps = canPrompt
            ? "Turn on \(appName) in \(pane). If it isn’t listed, click +."
            : "Click +, add \(appName), then choose Override System Protections (not Choose Apps)."
        return PermissionGuide(pane: pane, canPrompt: canPrompt, steps: steps)
    }
}
