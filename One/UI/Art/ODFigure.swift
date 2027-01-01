import SwiftUI

/// The receiver's drawing: the mac that sends on the left, this mac on the right, always. 408 by 190.
struct ODFigure: View {
    struct Callout {
        enum Place { case name, edge, picture }
        let number: Int, place: Place
    }

    private static let base = ODPen.Base(half: 78.25, top: 135.75, height: 8)
    private static let cable = MapCable(line: "M167 139.75H178C194 139.75 187 177.25 204 177.25S214 139.75 230 139.75H241",
                                        plugs: MapCable.plug(167, 1, 139.75, out: 9, behind: 4, height: 5.5)
                                            + MapCable.plug(241, -1, 139.75, out: 9, behind: 4, height: 5.5))
    let look: ODFigureLook
    var link = DeviceLink.cable
    /// One press moves it on: the screen of this mac is filled.
    var isHinted = false
    var callouts: [Callout] = []
    var active: Int?
    @Environment(\.odTheme) private var renderTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // A render has no motion either: its dashes must fall in the same place each time.
        let runs = look.link == .busy && !reduceMotion && renderTheme == nil
        TimelineView(.animation(paused: !runs)) { time in
            let phase = ODFigureLook.dashPhase(at: time.date.timeIntervalSinceReferenceDate, runs: runs)
            ODDrawing(ODSize.pageWidth, ODSize.figure) { draw($0, phase: phase) }
        }
        .overlay {
            ForEach(callouts, id: \.number) { ODCallout(number: $0.number, active: active == $0.number).position($0.place.centre) }
        }
        .accessibilityHidden(true)
    }

    private func draw(_ pen: ODPen, phase: CGFloat) {
        let palette = pen.palette
        // The macs lie over the start of each plug.
        if link != .wifi { drawLink(pen, Self.cable.line, plugs: Self.cable.plugs, phase: phase) }
        pen.mac(CGRect(x: 20, y: 44, width: 136, height: 88), fill: look.left == .picture ? palette.tx : nil, look: look.left, base: Self.base) { pen in
            guard look.left == .picture else { return }
            pen.window(x: look.window == .across ? 108 : 60, y: 70, w: 70, h: 42, clip: CGRect(x: 24, y: 48, width: 128, height: 82))
        }
        let picture = look.right == .picture, glass = DeviceKind.mac.art.screen
        pen.mac(DeviceKind.mac.art.body, fill: isHinted ? palette.press : picture ? palette.rx : nil, look: look.right, here: true, base: Self.base) { pen in
            if picture { pen.window(x: glass.minX - 44, y: glass.midY - 21, w: 70, h: 42, clip: glass) }
        }
        if link == .wifi { drawLink(pen, "M182 84q7 10 0 20M192 78q11 16 0 32M202 72q15 22 0 44M212 66q19 28 0 56", phase: phase) }
        if look.link == .bad { pen.line(Path(svg: "M196 88l16 16M212 88l-16 16"), stroke: palette.fault, width: 3) }
        if look.window == .inset {
            pen.line(Path(x: 264, y: 56, w: 80, h: 58, r: 3), fill: palette.rx)
            pen.line("M264 64h80")
            pen.line(Path(svg: "M344 66v40"), width: 4)
            // Control goes one way: from the transmitter to the receiver.
            if link != .wifi { pen.line("M182 92h42M217 85l7 7l-7 7") }
        }
        if look.sharesInput { pen.pointer(x: 357, y: 82) }
        for place in callouts.map(\.place) {
            guard let end = place.end else { continue }
            pen.hair(Path { $0.move(to: place.centre); $0.addLine(to: end) })
            pen.dot(end)
        }
    }

    private func drawLink(_ pen: ODPen, _ path: String, plugs: String? = nil, phase: CGFloat) {
        let stroke = switch look.link {
        case .open: pen.palette.edge
        case .bad: pen.palette.fault
        case .busy, .solid: pen.palette.ink
        }
        pen.line(Path(svg: path), stroke: stroke, dash: look.link == .solid ? [] : [4, 4], phase: phase, cap: plugs == nil ? .round : .butt)
        if let plugs { pen.context.fill(Path(svg: plugs), with: .color(stroke)) }
    }
}

private extension ODFigure.Callout.Place {
    var centre: CGPoint {
        switch self {
        case .name: CGPoint(x: 252, y: 172)
        case .edge: CGPoint(x: 344, y: 18)
        case .picture: CGPoint(x: 320, y: 18)
        }
    }

    /// Where the line from the number ends. The name needs none: it is next to it.
    var end: CGPoint? {
        switch self {
        case .name: nil
        case .edge: CGPoint(x: 344, y: 74)
        case .picture: CGPoint(x: 320, y: 58)
        }
    }
}
