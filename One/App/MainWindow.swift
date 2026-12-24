import SwiftUI

@MainActor
enum MainWindow {
    private static var window: NSWindow?

    static func show() {
        if window == nil {
            let w = SheetWindow(contentRect: NSRect(origin: .zero, size: MainSheet.size),
                                styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                                backing: .buffered, defer: false)
            w.title = "OpenDisplay"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            // An empty toolbar centres the title bar buttons in the 52 pt strip, and lets presses through to it.
            w.toolbar = NSToolbar()
            w.toolbarStyle = .unified
            w.titlebarSeparatorStyle = .none
            // Inside a plain view: as the content itself it makes the window taller by the toolbar.
            let sheet = NSHostingView(rootView: MainSheet(mode: AppMode.stored()).ignoresSafeArea())
            sheet.sizingOptions = []
            sheet.frame = NSRect(origin: .zero, size: MainSheet.size)
            sheet.autoresizingMask = [.width, .height]
            let content = NSView(frame: sheet.frame)
            content.addSubview(sheet)
            w.contentView = content
            // No key has the focus until the person presses Tab, or a question takes it.
            w.initialFirstResponder = content
            w.setFrame(NSRect(origin: .zero, size: MainSheet.size), display: true)
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

/// Escape closes the window when nothing on the sheet wants it.
private final class SheetWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        guard event.keyCode == 53 else { return super.keyDown(with: event) }
        // The cancel key of an open card comes first.
        if !performKeyEquivalent(with: event) { performClose(nil) }
    }

    // From a text field.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

/// The sheet of this mac's mode. Page 0 before one is chosen.
struct MainSheet: View {
    let mode: AppMode?
    var inMenuBar = false

    /// Shorter where the screen is: the page scrolls.
    @MainActor static var size: CGSize {
        CGSize(width: 440, height: min(640, NSScreen.main?.visibleFrame.height ?? 640))
    }

    var body: some View {
        sheet.frame(width: Self.size.width, height: Self.size.height)
    }

    @ViewBuilder private var sheet: some View {
        #if DEBUG
        // `-view <name>` shows a sample instead of the app.
        if let name = UserDefaults.standard.string(forKey: "view"), let view = RenderCommand.views[name]?() {
            // The drawings have no sheet that scrolls.
            if name.hasPrefix("figures") || name == "parts" { ScrollView { view }.padding(.top, 52) } else { view }
        } else { modeSheet }
        #else
        modeSheet
        #endif
    }

    @ViewBuilder private var modeSheet: some View {
        switch mode {
        case .transmitter: TransmitterSheet(inMenuBar: inMenuBar)
        case .receiver: ReceiverSheet(inMenuBar: inMenuBar)
        case nil: ODSheet(page: .constant(0), pages: []) {} notice: {} content: { ModePage { ModeSwitch.go($0) } }
        }
    }
}
