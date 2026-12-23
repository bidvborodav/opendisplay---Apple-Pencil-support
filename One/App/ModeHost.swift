import SwiftUI

@MainActor
enum MainWindow {
    private static var window: NSWindow?

    static func show() {
        if window == nil {
            let w = NSWindow(contentViewController:
                NSHostingController(rootView: ModeHost(mode: AppMode.stored())))
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.title = "OpenDisplay"
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

struct ModeHost: View {
    static let showWindowKey = "showWindowOnce"
    /// New pages show only behind `-ui v2` in Debug builds, until slice O.
    static var newInterface: Bool {
        #if DEBUG
        UserDefaults.standard.string(forKey: "ui") == "v2"
        #else
        false
        #endif
    }

    let mode: AppMode?
    @State private var wanted: AppMode?

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                ForEach(AppMode.allCases, id: \.self) { other in
                    Button(other.rawValue) { ask(other) }.disabled(other == mode)
                }
            }
            .padding(.top, 8)
            if let wanted {
                Text(wanted == .receiver
                     ? "switching to receiver ends every picture this mac sends. your windows move back here."
                     : "switching to transmitter ends the picture on this mac.")
                HStack {
                    Button("stay") { self.wanted = nil }
                    Button("end and switch") { go(wanted) }
                }
            }
            switch Self.newInterface ? nil : mode {
            case .transmitter: ContentView(controller: SenderController.shared, updater: nil)
            case .receiver: ReceiverContentView(controller: ReceiverController.shared, updater: nil)
            case nil where !Self.newInterface: Text("which mac is this?").padding(24)
            case nil:
                #if DEBUG
                // `-view <name>` shows one of the views that can be rendered.
                let name = UserDefaults.standard.string(forKey: "view") ?? "gallery"
                let view = RenderCommand.views[name]?()
                // The drawings have no sheet that scrolls.
                Group { if name.hasPrefix("figures") || name == "parts" { ScrollView { view } } else { view } }
                    .frame(height: 640)
                #else
                EmptyView()
                #endif
            }
        }
        .frame(width: 440)
    }

    private func ask(_ other: AppMode) {
        guard let mode else { return go(other) }
        let busy = mode == .transmitter ? SenderController.shared.running
                                        : ReceiverController.shared.connected
        if mode.asksBeforeSwitching(to: other, busy: busy) { wanted = other } else { go(other) }
    }

    // A relaunch is the whole teardown: no session is "disconnected", so no
    // device is opted out of connecting by itself.
    private func go(_ other: AppMode) {
        other.save()
        UserDefaults.standard.set(true, forKey: Self.showWindowKey)
        PermissionMonitor.relaunch()
    }
}
