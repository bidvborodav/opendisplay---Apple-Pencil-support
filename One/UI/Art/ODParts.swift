import SwiftUI

/// A small loose part. VoiceOver skips it: its name is always written beside it.
struct ODPart: View {
    enum Kind: CaseIterable { case mac, macClosed, ipad, iphone, android, pc, cable, router, wifi, keyboard, pointer }
    let kind: Kind
    var isNew = false

    var body: some View {
        ODDrawing(72, 56, draw: draw).frame(width: 72, height: 56).accessibilityHidden(true)
    }

    private func draw(_ pen: ODPen) {
        let new = isNew ? pen.palette.press : nil
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ fill: Color? = nil) {
            pen.line(Path(x: x, y: y, w: w, h: h, r: r), fill: fill)
        }
        switch kind {
        case .mac, .macClosed:
            pen.mac(CGRect(x: 14, y: 8, width: 44, height: 30), fill: new, look: kind == .mac ? .empty : .closed)
        case .ipad: box(13, 8, 46, 36, 5, new); box(17, 12, 38, 28, 2)
        case .iphone: box(11, 15, 50, 25, 6, new); box(14, 18, 44, 19, 3.5)
        case .android: box(11, 14, 50, 27, 4, new); box(18, 17, 40, 21, 2); pen.line("M14.5 27.5h.1")
        case .pc: pen.line(Path(svg: "M12 8h48v28h-48zM36 36v8M26 44h20"), fill: new)
        case .cable: pen.line("M18 18C50 18 22 40 54 40"); box(7, 13, 12, 10, 2, new); box(53, 35, 12, 10, 2, new)
        case .router: box(14, 32, 44, 12, 3, new); pen.line("M24 32V14M48 32V14M22 38h.1M28 38h.1M34 38h.1")
        case .wifi: pen.line("M14 26q22 -20 44 0M22 33q14 -12 28 0M30 40q6 -5 12 0M36 46h.1")
        case .keyboard:
            box(8, 16, 56, 26, 3, new)
            pen.line("M14 23h.1M21 23h.1M28 23h.1M35 23h.1M42 23h.1M49 23h.1M57 23h.1M16 29h.1M23 29h.1M30 29h.1M37 29h.1M44 29h.1M51 29h.1M24 36h24")
        case .pointer:
            pen.line(Path(svg: "M0 0" + ODPen.pointer).applying(.init(a: 1.9, b: 0, c: 0, d: 1.9, tx: 24, ty: 8)), fill: new)
        }
    }
}

/// One step without words. Only the new part is filled with `press`.
/// VoiceOver skips it: the caption beside it says the same.
struct ODStepArt: View {
    enum Scene: CaseIterable { case open, cable, press, drag, direct, router, push, flick }
    let scene: Scene
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODDrawing(180, 104, draw: draw).background(palette.panel).accessibilityHidden(true)
    }

    private func draw(_ pen: ODPen) {
        let (tx, rx, press) = (palette.tx, palette.rx, palette.press)
        func macs(_ left: Color? = nil, _ right: Color? = nil) {
            pen.mac(CGRect(x: 16, y: 26, width: 56, height: 38), fill: left)
            pen.mac(CGRect(x: 108, y: 26, width: 56, height: 38), fill: right)
        }
        func cable(new: Bool = false) {
            pen.line("M80 69C94 69 84 86 90 86S88 69 100 69")
            pen.plug(x: 76, y: 65, w: 8, new: new)
            pen.plug(x: 96, y: 65, w: 8, new: new)
        }
        func desktopWindow() { pen.line(Path(x: 113, y: 32, w: 34, h: 26, r: 2), fill: rx) }
        switch scene {
        case .open: macs(press, press)
        case .cable, .direct: macs(); cable(new: true)
        case .press:
            macs(); cable()
            pen.line(Path(x: 27, y: 40, w: 34, h: 13, r: 3), fill: press)
            pen.pointer(x: 48, y: 47)
        case .drag:
            macs(tx, rx); cable()
            pen.line(Path(x: 58, y: 36, w: 64, h: 20, r: 2.5), fill: press)
            pen.line("M58 42h64M74 14h30M98 9l6 5l-6 5")
        case .router:
            macs()
            pen.line("M44 72v14h32M136 72v14h-32")
            pen.line(Path(x: 76, y: 80, w: 28, h: 11, r: 2.5), fill: palette.paper)
            pen.line("M82 80v-9M98 80v-9")
        case .push:
            macs(tx); desktopWindow()
            pen.line(Path(svg: "M147 34v22"), stroke: press, width: 6)
            pen.line("M147 33v24M118 14h28M140 9l6 5l-6 5")
            pen.pointer(x: 138, y: 42)
        case .flick:
            macs(tx); desktopWindow()
            pen.line("M112 15q18 -10 34 0", dash: [3, 4])
            pen.line("M147 8l-1 7l-7 0")
            pen.pointer(x: 124, y: 40)
        }
    }
}

/// One touch control, drawn on a tablet, with its caption. Fingers are filled with `press`.
struct ODGesture: View {
    enum Kind: CaseIterable { case tap, drag, scroll }
    let kind: Kind
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(spacing: 6) {
            ODDrawing(124, 92, draw: draw).background(palette.panel)
            Text(caption).od(.note).foregroundStyle(palette.ink).multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(.isStaticText)
    }

    /// What the finger does, then what happens on the Mac.
    private var caption: String {
        switch kind {
        case .tap: "tap to click"
        case .drag: "slide to drag"
        // "slide two fingers to scroll" does not fit on one line.
        case .scroll: "two fingers to scroll"
        }
    }

    /// Without the drawing the words have to say more.
    private var spoken: String {
        switch kind {
        case .tap: "Tap with one finger to click."
        case .drag: "Slide one finger to drag, for example to move a window or select text."
        case .scroll: "Slide two fingers to scroll."
        }
    }

    private func draw(_ tablet: ODPen) {
        tablet.line(Path(x: 12, y: 10, w: 100, h: 72, r: 8), fill: palette.paper)
        tablet.line(Path(x: 19, y: 17, w: 86, h: 58, r: 3), fill: palette.rx)
        let pen = ODPen(tablet.context, palette, ink: palette.onRole)
        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        }
        func finger(_ x: CGFloat, _ y: CGFloat) { pen.line(circle(x, y, 7), fill: palette.press) }
        switch kind {
        case .tap: pen.line(circle(62, 46, 14), dash: [4, 4]); finger(62, 46)
        case .drag: pen.line("M44 46h40M78 40l6 6l-6 6"); finger(38, 46)
        case .scroll:
            finger(48, 54); finger(68, 54)
            pen.line("M48 42v-16M68 42v-16M43 31l5 -5l5 5M63 31l5 -5l5 5")
        }
    }
}
