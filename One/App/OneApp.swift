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
        TouchHelperCommand.runIfAsked()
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
    /// The icon in words.
    @Published var words = "not connected"

    init() {
        switch AppMode.stored() {
        case .transmitter: TransmitterModel.shared.$devices.map { $0.contains(where: \.state.isLive) }.assign(to: &$filled)
            TransmitterModel.shared.$devices.map { devices in
                ConnectHelp.count(devices) ?? Self.words(devices.contains(where: \.state.isLive))
            }.assign(to: &$words)
        case .receiver: ReceiverController.shared.$facts.map(\.streaming).assign(to: &$filled)
            ReceiverController.shared.$facts.map { Self.words($0.streaming) }.assign(to: &$words)
        case nil: return
        }
        PresentationStore.shared.$presentation.map { $0 == .menuBar }.assign(to: &$inserted)
    }

    private nonisolated static func words(_ connected: Bool) -> String { connected ? "connected" : "not connected" }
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
                  label: Text("OpenDisplay, \(menu.words)"))
        }
        .menuBarExtraStyle(.window)
        .commands { PageCommands() }
    }
}

final class OneAppDelegate: NSObject, NSApplicationDelegate {
    /// The mode this copy runs in. A switch saves the next one before the app quits.
    private var mode: AppMode?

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
        mode = AppMode.stored()
        if let mode {
            Sounds.start(mode)
            Announcer.start(mode)
        }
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

    // Each side says goodbye first, so the other Mac knows that the session is over.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if mode == .transmitter {
            Sounds.quit()
            let goodbyes = SenderController.shared.goodbyes
            guard !goodbyes.isEmpty || Sounds.remaining > 0 else { return .terminateNow }
            Goodbye.say(goodbyes, sound: Sounds.remaining) { NSApp.reply(toApplicationShouldTerminate: true) }
            return .terminateLater
        }
        guard ReceiverController.shared.active else { return .terminateNow }
        ReceiverController.shared.stop {
            DispatchQueue.main.async { NSApp.reply(toApplicationShouldTerminate: true) }
        }
        return .terminateLater
    }
}
