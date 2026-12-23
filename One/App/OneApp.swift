import Combine
import SwiftUI

@main
enum OneEntry {
    static func main() {
        // Answer a permission check and leave before any app state exists.
        if CommandLine.arguments.contains(PermissionMonitor.checkArgument) {
            exit(CGPreflightScreenCaptureAccess() ? 0 : 1)
        }
        #if DEBUG
        if RenderCommand.runIfAsked() { exit(0) }
        #endif
        if SingleCopy.handOver() { exit(0) }
        OneApp.main()
    }
}

/// Menu bar item, transmitter only. Reading `SenderController` starts the
/// search for receivers, so receiver mode must never touch it.
@MainActor
final class MenuBarState: ObservableObject {
    @Published var inserted = false
    @Published var filled = false

    init() {
        guard AppMode.stored() == .transmitter else { return }
        PresentationStore.shared.$presentation.map { $0 == .menuBar }.assign(to: &$inserted)
        SenderController.shared.$sessions.map { !$0.isEmpty }.assign(to: &$filled)
    }
}

struct OneApp: App {
    @NSApplicationDelegateAdaptor(OneAppDelegate.self) private var delegate
    @StateObject private var menu = MenuBarState()

    var body: some Scene {
        MenuBarExtra(isInserted: Binding(get: { menu.inserted }, set: { _ in })) {
            ModeHost(mode: .transmitter)
        } label: {
            Image(menu.filled ? "OpenDisplaySymbolFilled" : "OpenDisplaySymbol")
        }
        .menuBarExtraStyle(.window)
    }
}

final class OneAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        SingleCopy.showWindowWhenAsked()
        // Set by a mode change: a menu bar app would otherwise seem to vanish.
        let showOnce = UserDefaults.standard.bool(forKey: ModeHost.showWindowKey)
        UserDefaults.standard.removeObject(forKey: ModeHost.showWindowKey)
        switch AppMode.stored() {
        case .transmitter:
            _ = SenderController.shared   // starts the search
            let presentation = PresentationStore.shared.presentation
            NSApp.setActivationPolicy(presentation == .dock ? .regular : .accessory)
            if presentation != .menuBar || showOnce { MainWindow.show() }
        case .receiver:
            NSApp.setActivationPolicy(.regular)
            ReceiverController.shared.start()
            MainWindow.show()
        case nil:
            NSApp.setActivationPolicy(.regular)
            MainWindow.show()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication,
                                       hasVisibleWindows: Bool) -> Bool {
        MainWindow.show()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // A receiver says goodbye first, so the other Mac does not keep retrying.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard ReceiverController.shared.active else { return .terminateNow }
        ReceiverController.shared.stop {
            DispatchQueue.main.async { NSApp.reply(toApplicationShouldTerminate: true) }
        }
        return .terminateLater
    }
}
