#if DEBUG
import SwiftUI

/// The receiver's three pages with sample values, to compare and to test. Its keys change only the sample.
struct ReceiverDemo: View {
    @State var state = ReceiverState.waiting
    @State var page = 1
    var link = DeviceLink.cable
    @State var shares = false
    @State var permission = PermissionAnswer.missing
    @State var tried = false
    var minor = 0
    var major = 26
    var otherIsOld = false
    var asking = false
    /// The pointer goes home by itself after this many seconds.
    var leavesAfter: Double?
    @State private var name = "Spare Mac"
    @State private var presentation = AppPresentation.dock
    @State private var pressed = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: ["receive", "share input", "app"]) {
            Text(pressed).od(.note).foregroundStyle(palette.muted)
        } notice: {} content: {
            switch page {
            case 1:
                ReceivePage(state: state, sender: "Studio Mac", link: link, name: $name, computerName: "MacBook Air",
                            picture: "3024 × 1900 at 60 fps", otherIsOld: otherIsOld) {
                    switch $0 {
                    case .showWindow: (pressed, state) = ("showed window", .receiving)
                    case .fullScreen: pressed = "went full screen"
                    case .checkForUpdates: pressed = "checked"
                    }
                }
            case 2:
                SharePage(state: state, sender: "Studio Mac", link: link, isOn: $shares, permission: permission, tried: tried,
                          os: .init(majorVersion: major, minorVersion: minor, patchVersion: 0), appName: "OpenDisplay",
                          asking: asking) { key in
                    pressed = "pressed \(key.rawValue)"
                    (tried, permission) = (false, key == .resetEntry ? .missing : .allowed)
                }
            default:
                AppPage(number: "3", quitNote: "the other mac removes this display.", presentation: $presentation) {
                    pressed = "\($0)"
                }
            }
        }
        .onChange(of: shares) { if !shares, state == .shared { state = .receiving } }
        .task {
            guard let leavesAfter else { return }
            try? await Task.sleep(for: .seconds(leavesAfter))
            state = .receiving
        }
    }

    @MainActor static var views: [String: () -> AnyView] {
        var all: [String: ReceiverDemo] = [
            "receive-old-other": ReceiverDemo(state: .update, otherIsOld: true),
            "share-off": ReceiverDemo(page: 2),
            "share-wifi": ReceiverDemo(state: .receiving, page: 2, link: .wifi, shares: true, permission: .allowed),
            "share-waiting": ReceiverDemo(page: 2, shares: true),
            "share-missing": ReceiverDemo(state: .receiving, page: 2, shares: true),
            "share-steps": ReceiverDemo(state: .receiving, page: 2, shares: true, minor: 3, major: 27),
            "share-lost": ReceiverDemo(state: .receiving, page: 2, shares: true, permission: .lost),
            "share-on": ReceiverDemo(state: .receiving, page: 2, shares: true, permission: .allowed),
            "share-in-use": ReceiverDemo(state: .shared, page: 2, shares: true, permission: .allowed),
            "share-asking": ReceiverDemo(state: .shared, page: 2, shares: true, permission: .allowed, asking: true),
            "share-asking-leaves": ReceiverDemo(state: .shared, page: 2, shares: true, permission: .allowed, asking: true, leavesAfter: 4),
            "receiver-app": ReceiverDemo(state: .receiving, page: 3),
        ]
        for state in ReceiverState.allCases {
            all["receive-\(state)"] = ReceiverDemo(state: state)
            all["receive-\(state)-wifi"] = ReceiverDemo(state: state, link: .wifi)
        }
        return all.mapValues { demo in { AnyView(demo) } }
    }
}
#endif
