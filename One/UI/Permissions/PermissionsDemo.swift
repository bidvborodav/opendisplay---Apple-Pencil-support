#if DEBUG
import SwiftUI

/// Page 2 with sample answers, to compare and to test. A key changes the answer, and no setting.
struct PermissionsDemo: View {
    @State var answers: [OnePermission: PermissionAnswer]
    @State var tried: Set<OnePermission> = []
    var minor = 0
    var major = 26
    /// The question before a switch stands over the page.
    @State var wanted: AppMode?
    @State private var page = 2
    @State private var pressed = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: TransmitterPage.names) {
            Text(pressed).od(.note).foregroundStyle(palette.muted)
        } notice: {
            if let wanted { ModeNotice(wanted: wanted) { self.wanted = nil } go: { self.wanted = nil } }
        } content: {
            PermissionsPage(answers: answers, tried: tried, os: .init(majorVersion: major, minorVersion: minor, patchVersion: 0),
                            appName: "OpenDisplay") { permission, key in
                pressed = "pressed \(key.rawValue)"
                tried.remove(permission)
                answers[permission] = key == .resetEntry ? .off : .allowed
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
            add("missing", .missing, .off)
            add("next", .allowed, .off)
            add("off", .off, .off)
            add("relaunch", .relaunch, .off)
            add("allowed", .allowed, .allowed, .allowed)
            add("network", .allowed, .allowed, .missing)
            all["permissions-\(os)-tried"] = PermissionsDemo(
                answers: [.screenRecording: .allowed, .accessibility: .off, .localNetwork: .unknown],
                tried: [.accessibility], minor: minor, major: major)
            all["permissions-\(os)-not-recognised"] = PermissionsDemo(
                answers: [.screenRecording: .missing, .accessibility: .off, .localNetwork: .unknown],
                tried: [.screenRecording], minor: minor, major: major)
        }
        all["permissions-asking"] = PermissionsDemo(
            answers: [.screenRecording: .allowed, .accessibility: .allowed, .localNetwork: .allowed], minor: 3, major: 27, wanted: .receiver)
        return all.mapValues { demo in { AnyView(demo) } }
    }
}
#endif
