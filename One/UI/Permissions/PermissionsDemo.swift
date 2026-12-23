#if DEBUG
import SwiftUI

/// Page 3 with sample answers, to compare and to test. A key changes the answer, and no setting.
struct PermissionsDemo: View {
    @State var answers: [OnePermission: PermissionAnswer]
    @State var tried: Set<OnePermission> = []
    var minor = 0
    var major = 26
    @State private var page = 3
    @State private var pressed = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: ["connect", "picture", "permissions", "app"]) {
            Text(pressed).od(.note).foregroundStyle(palette.muted)
        } notice: {} content: {
            PermissionsPage(answers: answers, tried: tried, os: .init(majorVersion: major, minorVersion: minor, patchVersion: 0),
                            appName: "OpenDisplay") { permission, key in
                pressed = "pressed \(key.rawValue)"
                tried.remove(permission)
                answers[permission] = key == .resetEntry ? .missing : .allowed
            }
        }
    }

    @MainActor static var views: [String: () -> AnyView] {
        var all: [String: PermissionsDemo] = [:]
        let systems = [("14", 14, 0), ("26", 26, 0), ("27.0", 27, 0), ("27.3", 27, 3)]
        for (os, major, minor) in systems {
            func add(_ name: String, _ screen: PermissionAnswer, _ control: PermissionAnswer, _ network: PermissionAnswer = .unknown) {
                all["permissions-\(os)-\(name)"] = PermissionsDemo(
                    answers: [.screenRecording: screen, .accessibility: control, .localNetwork: network], minor: minor, major: major)
            }
            add("missing", .missing, .missing)
            add("next", .allowed, .missing)
            add("lost", .allowed, .lost)
            add("relaunch", .relaunch, .missing)
            add("allowed", .allowed, .allowed, .allowed)
            add("network", .allowed, .allowed, .missing)
            all["permissions-\(os)-tried"] = PermissionsDemo(
                answers: [.screenRecording: .missing, .accessibility: .missing, .localNetwork: .unknown],
                tried: [.screenRecording, .accessibility], minor: minor, major: major)
            all["permissions-\(os)-tried-next"] = PermissionsDemo(
                answers: [.screenRecording: .allowed, .accessibility: .missing, .localNetwork: .unknown],
                tried: [.accessibility], minor: minor, major: major)
        }
        return all.mapValues { demo in { AnyView(demo) } }
    }
}
#endif
