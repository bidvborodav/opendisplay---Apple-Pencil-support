import Carbon.HIToolbox
import SwiftUI

@MainActor
enum MainWindow {
    private static var window: NSWindow?
    static var isKey: Bool { window?.isKeyWindow == true }
    static var isVisible: Bool { window?.isVisible == true }

    static func show() {
        if window == nil {
            let w = SheetWindow(contentRect: NSRect(origin: .zero, size: MainSheet.size),
                                styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                                backing: .buffered, defer: false)
            w.title = "OpenDisplay"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            // An empty toolbar centres the title bar buttons in the 52 pt strip.
            w.toolbar = NSToolbar()
            w.toolbarStyle = .unified
            w.titlebarSeparatorStyle = .none
            // Inside a plain view: as the content itself it makes the window taller by the toolbar.
            let sheet = NSHostingView(rootView: MainSheet(mode: AppMode.stored()))
            // Otherwise the page's scroll view grows under the title bar and takes the presses on the plate.
            sheet.safeAreaRegions = []
            sheet.sizingOptions = []
            sheet.frame = NSRect(origin: .zero, size: MainSheet.size)
            sheet.autoresizingMask = [.width, .height]
            let content = NSView(frame: sheet.frame)
            // macOS keeps presses near the title bar for moving the window, except where a control lies
            // in the content view. One in the sheet does not count. The open plate is 242 pt wide.
            let strip = ODSize.strip, plate: CGFloat = 260
            let top = NSRect(x: sheet.frame.width - plate, y: sheet.frame.height - strip, width: plate, height: strip)
            let page = NSRect(x: 0, y: 0, width: sheet.frame.width, height: sheet.frame.height - strip)
            for area in [top, page] {
                let control = NSControl(frame: area)
                control.setAccessibilityElement(false)
                control.refusesFirstResponder = true
                content.addSubview(control)
            }
            content.addSubview(sheet)
            w.contentView = content
            w.setFrame(NSRect(origin: .zero, size: MainSheet.size), display: true)
            w.isReleasedWhenClosed = false
            w.center()
            window = w
            w.makeKeyAndOrderFront(nil)
            // No key has the focus until the person presses Tab, or a question takes it.
            // Not with `initialFirstResponder`: Tab starts from that view, and then moves nothing.
            w.makeFirstResponder(nil)
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

/// Escape closes the window when nothing on the sheet wants it.
private final class SheetWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        guard Int(event.keyCode) == kVK_Escape else { return super.keyDown(with: event) }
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
        CGSize(width: ODSize.sheetWidth, height: min(ODSize.sheetHeight, NSScreen.main?.visibleFrame.height ?? ODSize.sheetHeight))
    }

    var body: some View {
        sheet.frame(width: Self.size.width, height: Self.size.height)
    }

    @ViewBuilder private var sheet: some View {
        #if DEBUG
        // `-view <name>` shows a sample instead of the app.
        if let name = UserDefaults.standard.string(forKey: "view"), let view = RenderCommand.views[name]?() {
            // The drawings have no sheet that scrolls.
            if name.hasPrefix("figures") || name == "parts" { ScrollView { view }.padding(.top, ODSize.strip) } else { view }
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
