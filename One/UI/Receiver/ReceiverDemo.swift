#if DEBUG
import SwiftUI

/// The receiver's two pages with sample values, to compare and to test. Its keys change only the sample.
struct ReceiverDemo: View {
    @State var state = ReceiverState.waiting
    @State var page = 1
    @State var picked: ReceivePage.Part?
    var link = DeviceLink.cable
    @State var shares = false
    @State var permission = PermissionAnswer.off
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
        ODSheet(isDrawing: page == 1, page: $page, pages: ReceiverPage.names) {
            Text(pressed).od(.note).foregroundStyle(palette.muted)
        } notice: {} content: {
            switch page {
            case 1:
                ReceivePage(state: state, sender: "Studio Mac", link: link, name: $name, computerName: "MacBook Air",
                            picture: "3024 × 1900 at 60 fps", otherIsOld: otherIsOld, shares: $shares, permission: permission, tried: tried,
                            os: .init(majorVersion: major, minorVersion: minor, patchVersion: 0), appName: "OpenDisplay", picked: $picked,
                            asking: asking) {
                    switch $0 {
                    case .showWindow: (pressed, state) = ("showed window", .receiving)
                    case .fullScreen: pressed = "went full screen"
                    case .checkForUpdates: pressed = "checked"
                    case .permission(let key):
                        pressed = "pressed \(key.rawValue)"
                        (tried, permission) = (false, key == .resetEntry ? .off : .allowed)
                    }
                }
            default:
                AppPage(quitNote: "the other mac removes this display.", presentation: $presentation, sounds: .constant(true)) {
                    pressed = "\($0)"
                }
            }
        }
        .onChange(of: page) { picked = nil }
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
            "receive-mac": ReceiverDemo(state: .receiving, picked: .me),
            "receive-mac-waiting": ReceiverDemo(picked: .me),
            "receive-mac-update": ReceiverDemo(state: .update, picked: .me),
            "share-off": ReceiverDemo(state: .receiving, picked: .other),
            "share-wifi": ReceiverDemo(state: .receiving, picked: .other, link: .wifi, shares: true, permission: .allowed),
            "share-missing": ReceiverDemo(state: .receiving, picked: .other, shares: true),
            "share-steps": ReceiverDemo(state: .receiving, picked: .other, shares: true, minor: 3, major: 27),
            "share-tried": ReceiverDemo(state: .receiving, picked: .other, shares: true, tried: true),
            "share-on": ReceiverDemo(state: .receiving, picked: .other, shares: true, permission: .allowed),
            "share-in-use": ReceiverDemo(state: .shared, picked: .other, shares: true, permission: .allowed),
            "share-asking": ReceiverDemo(state: .shared, picked: .other, shares: true, permission: .allowed, asking: true),
            "share-asking-leaves": ReceiverDemo(state: .shared, picked: .other, shares: true, permission: .allowed, asking: true, leavesAfter: 4),
            "receiver-app": ReceiverDemo(state: .receiving, page: 2),
        ]
        for state in ReceiverState.allCases {
            all["receive-\(state)"] = ReceiverDemo(state: state)
            all["receive-\(state)-wifi"] = ReceiverDemo(state: state, link: .wifi)
        }
        return all.mapValues { demo in { AnyView(demo) } }
    }
}
#endif
