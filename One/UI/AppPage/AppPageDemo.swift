#if DEBUG
import SwiftUI

/// Page 4 with sample devices, to compare and to test. Its keys change only the sample.
struct AppPageDemo: View {
    @State var presentation = AppPresentation.menuBar
    @State var macs: [DeviceItem] = []
    @State var live = 0
    var canCheckForUpdates = true
    var asking: DeviceItem.ID?
    /// The mac leaves by itself after this many seconds.
    var leavesAfter: Double?
    @State private var page = 4
    @State private var sounds = true
    @State private var pressed = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: TransmitterPage.names) {
            Text(pressed).od(.note).foregroundStyle(palette.muted)
        } notice: {} content: {
            AppPage(presentation: $presentation, sounds: $sounds, macs: macs, live: live, canCheckForUpdates: canCheckForUpdates,
                    asking: asking) {
                switch $0 {
                case .shutDown(let id):
                    pressed = "shut down \(id)"
                    macs.removeAll { $0.id == id }
                    live -= 1
                case .disconnectAll: (pressed, macs, live) = ("disconnected all", [], 0)
                case .showLogs: pressed = "showed logs"
                case .checkForUpdates: pressed = "checked"
                case .quit: pressed = "pressed quit"
                }
            }
        }
        .task {
            guard let leavesAfter else { return }
            try? await Task.sleep(for: .seconds(leavesAfter))
            macs = []
        }
    }

    @MainActor static var views: [String: () -> AnyView] {
        let spare = DeviceItem(id: "mac", name: "Spare Mac", kind: .mac, link: .cable, state: .extending)
        let old = DeviceItem(id: "imac", name: "Old iMac", kind: .mac, link: .cable, state: .extending)
        // Taller than the window.
        let many = (1...6).map { DeviceItem(id: "\($0)", name: "Mac \($0)", kind: .mac, link: .cable, state: .extending) }
        return ["app": AppPageDemo(macs: [spare], live: 1),
                "app-none": AppPageDemo(),
                "app-dock": AppPageDemo(presentation: .dock, macs: [spare], live: 1),
                "app-background": AppPageDemo(presentation: .background, macs: [spare], live: 1),
                "app-two": AppPageDemo(macs: [spare], live: 2),
                "app-two-macs": AppPageDemo(macs: [spare, old], live: 2),
                "app-many": AppPageDemo(macs: many, live: 6),
                "app-asking": AppPageDemo(macs: [spare], live: 1, asking: "mac"),
                "app-asking-two": AppPageDemo(macs: [spare], live: 2, asking: "mac"),
                "app-asking-leaves": AppPageDemo(macs: [spare], live: 1, asking: "mac", leavesAfter: 4),
                "app-checking": AppPageDemo(canCheckForUpdates: false)]
            .mapValues { demo in { AnyView(demo) } }
    }
}
#endif
