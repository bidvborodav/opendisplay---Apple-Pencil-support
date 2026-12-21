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
    /// Granted before and not now, e.g. macOS no longer matches the old entry.
    case lost
}

/// How to get one permission on one macOS version.
struct PermissionGuide {
    /// The pane's name in Privacy & Security.
    let pane: String
    /// Whether macOS still shows its own permission dialog on request.
    let canPrompt: Bool
    let steps: String
}

enum PermissionPolicy {
    static func state(granted: Bool, wasGranted: Bool) -> PermissionState {
        granted ? .granted : wasGranted ? .lost : .missing
    }

    static func guide(for kind: PermissionKind, os: OperatingSystemVersion,
                      appName: String) -> PermissionGuide {
        // macOS 27.3 split Accessibility and is reported to stop prompting.
        let manual = (os.majorVersion, os.minorVersion) >= (27, 3)
        let pane: String
        switch kind {
        case .screenRecording:
            pane = os.majorVersion >= 15 ? "Screen & System Audio Recording" : "Screen Recording"
        case .accessibility:
            pane = manual ? "System & App Protection Override"
                : os.majorVersion >= 27 ? "Device Control and Data Access" : "Accessibility"
        }
        let steps: String
        if !manual {
            steps = "Turn on \(appName) in \(pane). If it isn’t listed, click +."
        } else if kind == .screenRecording {
            steps = "In \(pane), click +, choose \(appName) and turn it on. "
                + "If macOS asks, choose Quit & Reopen."
        } else {
            // "Choose Apps" grants control of named apps only, which is not
            // enough to post input anywhere on a display.
            steps = "In \(pane), click +, choose \(appName), then Override System Protections "
                + "(not Choose Apps). macOS shows a warning and asks for your password."
        }
        // An entry left by another build of the app looks on but does nothing.
        let stale = manual ? " Already listed but not working? Remove it with − and add it again." : ""
        return PermissionGuide(pane: pane, canPrompt: !manual, steps: steps + stale)
    }
}
