import SwiftUI

/// Turns the pages of the sheet it lies behind, with the number keys. Only while the sheet's own window has the keyboard.
/// Nothing on the sheet has the focus when it opens, so SwiftUI would not hear these keys.
struct ODPageKeys: NSViewRepresentable {
    let count: Int
    let turn: (Int) -> Void

    func makeNSView(context: Context) -> Listener { Listener() }
    func updateNSView(_ view: Listener, context: Context) { (view.count, view.turn) = (count, turn) }

    final class Listener: NSView {
        var count = 0
        var turn: (Int) -> Void = { _ in }
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = window == nil ? nil : NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, let window, event.window === window,
                      let page = PageKey.page(for: event.keyCode, event.modifierFlags,
                                              isTyping: window.firstResponder is NSText, count: count) else { return event }
                turn(page)
                return nil
            }
        }
    }
}
