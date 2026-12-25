import SwiftUI

/// The open page, for the sheet and the View menu.
@MainActor
final class ReceiverPages: ObservableObject {
    static let shared = ReceiverPages()
    @Published var page = ReceiverPage.receive
}

/// The three pages of the mac that is a screen.
struct ReceiverSheet: View {
    var inMenuBar = false
    @ObservedObject private var controller = ReceiverController.shared
    @ObservedObject private var permissions = PermissionModel.shared
    @ObservedObject private var app = PresentationStore.shared
    @AppStorage(Sounds.key) private var sounds = true
    @AppStorage("receiverName") private var name = ""
    @AppStorage(PortalInjector.enabledKey) private var shares = false
    @ObservedObject private var pages = ReceiverPages.shared
    /// The mode in the question.
    @State private var wanted: AppMode?

    // The sender does not say its name.
    static let sender = "the other mac"
    private static let computerName = Host.current().localizedName ?? "Mac"

    var body: some View {
        let facts = controller.facts, state = ReceiverState(facts)
        ODSheet(inMenuBar: inMenuBar, page: Binding { pages.page.rawValue } set: { pages.page = ReceiverPage(rawValue: $0) ?? .receive },
                pages: ReceiverPage.names) {
            ModePlate(mode: .receiver, asking: wanted != nil) {
                if AppMode.receiver.asksBeforeSwitching(to: $0, busy: facts.connected) { wanted = $0 } else { ModeSwitch.go($0) }
            }
        } notice: {
            if let wanted { ModeNotice(wanted: wanted) { self.wanted = nil } go: { ModeSwitch.go(wanted) } }
        } content: {
            switch pages.page {
            case .receive:
                ReceivePage(state: state, sender: Self.sender, link: facts.link,
                            name: Binding { name } set: { controller.setAdvertisedName($0) }, computerName: Self.computerName,
                            picture: facts.picture ?? "", otherIsOld: facts.outdated == .otherMac, canCheckForUpdates: false) {
                    switch $0 {
                    case .showWindow: controller.showWindow()
                    case .fullScreen: controller.enterFullScreen()
                    case .checkForUpdates: break // no updates before the release
                    }
                }
            case .control:
                SharePage(state: state, sender: Self.sender, link: facts.link, isOn: Binding { shares } set: {
                    shares = $0
                    controller.sharedInputChanged($0)
                }, permission: permissions.accessibility, tried: permissions.tried.contains(.accessibility),
                          appName: permissions.appName) { permissions.act(.accessibility, $0) }
            case .app:
                AppPage(quitNote: "the other mac removes this display.", presentation: $app.presentation, sounds: $sounds,
                        canCheckForUpdates: false) {
                    switch $0 {
                    case .showLogs: Log.revealInFinder()
                    case .quit: NSApp.terminate(nil)
                    case .shutDown, .disconnectAll, .checkForUpdates: break // not offered here
                    }
                }
            }
        }
    }
}
