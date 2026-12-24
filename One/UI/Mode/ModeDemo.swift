#if DEBUG
import SwiftUI

/// Page 0, then an empty sheet with the plate. Its keys change only the sample.
struct ModeDemo: View {
    @State var mode: AppMode?
    var only: AppMode?
    var isOpen = false
    var isBusy = false
    @State var wanted: AppMode?
    var inMenuBar = false
    @State private var page = 1
    @State private var pressed = 0
    @Environment(\.odPalette) private var palette

    var body: some View {
        if let mode {
            ODSheet(inMenuBar: inMenuBar, page: $page,
                    pages: mode == .transmitter ? ["connect", "picture", "permissions", "app"] : ["receive", "share input", "app"]) {
                ModePlate(mode: mode, only: only, isOpen: isOpen, asking: wanted != nil) {
                    if mode.asksBeforeSwitching(to: $0, busy: isBusy) { wanted = $0 } else { self.mode = $0 }
                }
            } notice: {
                if let wanted {
                    ModeNotice(wanted: wanted) { self.wanted = nil } go: { (self.mode, self.wanted) = (wanted, nil) }
                }
            } content: {
                ODHead(number: "1", title: mode == .transmitter ? "connect" : "receive") {}
                Text("this mac is the \(mode.rawValue).").od(.body).foregroundStyle(palette.ink).padding(.bottom, 12)
                ODKey("outside") { pressed += 1 }
                Text("pressed \(pressed)").od(.note).foregroundStyle(palette.muted)
            }
        } else {
            ODSheet(page: $page, pages: []) {} notice: {} content: { ModePage(only: only) { mode = $0 } }
        }
    }

    @MainActor static var views: [String: () -> AnyView] {
        [
            "mode": ModeDemo(),
            "mode-receive-only": ModeDemo(only: .receiver),
            "mode-transmitter": ModeDemo(mode: .transmitter),
            "mode-transmitter-open": ModeDemo(mode: .transmitter, isOpen: true),
            "mode-receiver": ModeDemo(mode: .receiver),
            "mode-receiver-open": ModeDemo(mode: .receiver, isOpen: true),
            "mode-receiver-only-open": ModeDemo(mode: .receiver, only: .receiver, isOpen: true),
            "mode-busy": ModeDemo(mode: .transmitter, isBusy: true),
            "mode-asking": ModeDemo(mode: .transmitter, isBusy: true, wanted: .receiver),
            "mode-asking-receiver": ModeDemo(mode: .receiver, isBusy: true, wanted: .transmitter),
            "mode-menu-bar": ModeDemo(mode: .receiver, isOpen: true, inMenuBar: true),
        ].mapValues { demo in { AnyView(demo) } }
    }
}
#endif
