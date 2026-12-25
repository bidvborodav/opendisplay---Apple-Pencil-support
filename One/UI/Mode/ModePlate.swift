import Carbon.HIToolbox
import SwiftUI

private enum PlateSize {
    static let art = CGSize(width: 25, height: 15)
    static let arrow = CGSize(width: 10, height: 14)
    /// The two arrows and the space after them.
    static let arrows = arrow.width + ODSpace.s2
}

/// The mode of this mac, at the right end of the top strip. Folded it shows the active mode;
/// a press unfolds the other one.
struct ModePlate: View {
    let mode: AppMode
    /// The one mode this version of macOS can have. Nil when it can have both.
    var only: AppMode?
    @State var isOpen = false
    /// The question before a switch is open. The plate asked, so it gets the focus back.
    var asking = false
    let choose: (AppMode) -> Void
    @FocusState private var focus: AppMode?
    @Environment(\.odPalette) private var palette
    @Environment(\.odTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppMode.allCases, id: \.self, content: key)
        }
        .padding(ODStroke.hair)
        .background(palette.paper)
        .clipShape(shape)
        .overlay { shape.strokeBorder(palette.ink, lineWidth: ODStroke.hair) }
        // A render cannot draw an AppKit view. It goes at once, or it takes the next Escape while the plate folds.
        .background { if isOpen, theme == nil { FoldWatch(fold: fold).transition(.identity) } }
        .animation(reduceMotion ? nil : .od, value: isOpen)
        .onChange(of: asking) { if !asking { focus = mode } }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("app mode")
        .accessibilityAction(.escape, fold)
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: ODRadius.key) }

    private func key(_ id: AppMode) -> some View {
        let on = id == mode, struck = only != nil && only != id, shown = on || isOpen
        let colour = on ? palette.onRole : struck ? palette.muted : palette.ink
        return Button { press(id) } label: {
            HStack(spacing: ODSpace.s2) {
                ODDrawing(30, 18) { id.draw($0, colour) }.frame(width: PlateSize.art.width, height: PlateSize.art.height)
                Text(id.rawValue).strikethrough(struck).od(.note, medium: true).lineLimit(1)
            }
            .foregroundStyle(colour)
            .frame(width: id.width)
        }
        .buttonStyle(Press())
        .frame(width: shown ? id.width + (on && !isOpen ? PlateSize.arrows : 0) : 0, height: ODSize.keyFace, alignment: .leading)
        .overlay(alignment: .trailing) {
            if on {
                ODDrawing(10, 14) { $0.line("M2 5l3 -3l3 3M2 9l3 3l3 -3", stroke: colour) }
                    .frame(width: PlateSize.arrow.width, height: PlateSize.arrow.height).padding(.trailing, ODSpace.s2)
                    .opacity(isOpen ? 0 : 1)
                    .allowsHitTesting(false)
            }
        }
        .background(!on ? struck ? palette.panel : palette.paper : id == .transmitter ? palette.tx : palette.rx)
        .overlay(alignment: .leading) { if isOpen, id == .receiver { palette.ink.frame(width: ODStroke.hair) } }
        .clipped()
        .contentShape(Rectangle())
        .focusEffectDisabled()
        .focused($focus, equals: id)
        // The manual's focus colour is too close to the blue of an active mode.
        .odFocusRing(focus == id, color: on ? palette.onRole : palette.focus, offset: -1)
        // Out of the Tab order too while it is folded away.
        .disabled(!shown || struck)
        .help(struck ? "\(id.rawValue) needs macOS 14 or later" : "")
        .accessibilityHidden(!shown)
        .accessibilityLabel(struck ? "\(id.rawValue), needs macOS 14 or later" : id.rawValue)
        .accessibilityHint(on ? isOpen ? "keeps this mode" : "shows both modes" : "")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func press(_ id: AppMode) {
        guard isOpen else { return isOpen = true }
        fold()
        if id != mode { choose(id) }
    }

    private func fold() {
        if focus != nil { focus = mode }
        isOpen = false
    }

    private struct Press: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
    }
}

private extension AppMode {
    var width: CGFloat { self == .transmitter ? 128 : 112 }

    /// The arrow leaves the transmitter's screen and enters the receiver's.
    func draw(_ pen: ODPen, _ colour: Color) {
        let sends = self == .transmitter
        pen.line(Path(x: sends ? 1 : 13, y: 2, w: 16, h: 11, r: 2), stroke: colour)
        pen.line(sends ? "M0 15.5h18M10 7.5h18M24 3.5l4 4l-4 4" : "M12 15.5h18M1 7.5h20M17 3.5l4 4l-4 4", stroke: colour)
    }
}

/// While the plate is open: a press outside folds it and still does its work, Escape only folds it.
/// A mouse press gives a button no focus, so SwiftUI would not hear that Escape.
private struct FoldWatch: NSViewRepresentable {
    let fold: () -> Void

    func makeNSView(context: Context) -> Watch { Watch() }
    func updateNSView(_ view: Watch, context: Context) { view.fold = fold }

    final class Watch: NSView {
        var fold = {}
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self] event in
                guard let self, event.window === self.window else { return event }
                if event.type == .keyDown {
                    guard Int(event.keyCode) == kVK_Escape else { return event }
                    self.fold()
                    return nil
                }
                if !self.bounds.contains(self.convert(event.locationInWindow, from: nil)) { self.fold() }
                return event
            }
        }
    }
}
