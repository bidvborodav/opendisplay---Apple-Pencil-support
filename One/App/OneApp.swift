import Combine
import SwiftUI

@main
enum OneEntry {
    static func main() {
        // Answer a permission check and leave before any app state exists.
        if CommandLine.arguments.contains(PermissionMonitor.checkArgument) {
            exit(PermissionMonitor.checkScreenRecording().rawValue)
        }
        #if DEBUG
        if RenderCommand.runIfAsked() { exit(0) }
        #endif
        if SingleCopy.handOver() { exit(0) }
        // The menu bar is the first choice of the mac that sends. A screen starts in the Dock.
        if AppMode.stored() == .receiver {
            UserDefaults.standard.register(defaults: ["presentation": AppPresentation.dock.rawValue])
        }
        OneApp.main()
    }
}

/// Reading `SenderController` starts the
/// search for receivers, so receiver mode must never touch it.
@MainActor
final class MenuBarState: ObservableObject {
    @Published var inserted = false
    @Published var filled = false

    init() {
        switch AppMode.stored() {
        case .transmitter: TransmitterModel.shared.$devices.map { $0.contains(where: \.state.isLive) }.assign(to: &$filled)
        case .receiver: ReceiverController.shared.$facts.map(\.streaming).assign(to: &$filled)
        case nil: return
        }
        PresentationStore.shared.$presentation.map { $0 == .menuBar }.assign(to: &$inserted)
    }
}

struct OneApp: App {
    @NSApplicationDelegateAdaptor(OneAppDelegate.self) private var delegate
    @StateObject private var menu = MenuBarState()

    var body: some Scene {
        MenuBarExtra(isInserted: Binding(get: { menu.inserted }, set: { _ in })) {
            if menu.inserted { MainSheet(mode: AppMode.stored(), inMenuBar: true) }
        } label: {
            // Without a label VoiceOver speaks the name of the picture.
            Image(menu.filled ? "OpenDisplaySymbolFilled" : "OpenDisplaySymbol",
                  label: Text(menu.filled ? "OpenDisplay, connected" : "OpenDisplay, not connected"))
        }
        .menuBarExtraStyle(.window)
    }
}

final class OneAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        SingleCopy.showWindowWhenAsked()
        let showOnce = ModeSwitch.takeShowWindow()
        switch AppMode.stored() {
        case .transmitter: _ = SenderController.shared   // starts the search
        case .receiver: ReceiverController.shared.start()
        case nil:
            NSApp.setActivationPolicy(.regular)
            return MainWindow.show()
        }
        if let mode = AppMode.stored() { Announcer.start(mode) }
        let presentation = PresentationStore.shared.presentation
        NSApp.setActivationPolicy(presentation == .dock ? .regular : .accessory)
        let resumes = AppMode.stored() == .transmitter && TransmitterModel.shared.resumes
        if presentation != .menuBar || showOnce || resumes { MainWindow.show() }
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
