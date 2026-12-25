import SwiftUI

/// The main figure: the transmitter on the left, the receiver on the right, always.
struct ODFigure: View {
    struct Callout {
        enum Place { case screen, link, name, edge, picture }
        let number: Int
        let place: Place
        /// The name of the row it belongs to.
        let label: String
    }

    private let look: ODFigureLook, word: String?, isTransmitter: Bool
    private let left: String, right: String, kind: DeviceKind, link: DeviceLink
    private let size: String?, callouts: [Callout], active: Int?, onCallout: ((Int) -> Void)?
    @Environment(\.odPalette) private var palette
    @Environment(\.odTheme) private var renderTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// On the transmitter. `size` is the size of the picture, such as "1512 × 950".
    /// `isExample` explains a setting, so it does not speak of a live state.
    init(_ state: TransmitterState, receiver: String, kind: DeviceKind = .mac, link: DeviceLink = .cable,
         windowed: Bool = false, isExample: Bool = false, size: String? = nil, callouts: [Callout] = [],
         active: Int? = nil, onCallout: ((Int) -> Void)? = nil) {
        look = ODFigureLook(state, kind: kind, windowed: windowed)
        (word, isTransmitter, self.kind, self.link) = (isExample ? nil : state.word, true, kind, link)
        (left, right) = ("this mac", state == .idle && kind == .mac ? "no receiver" : receiver)
        (self.size, self.callouts, self.active, self.onCallout) = (size, callouts, active, onCallout)
    }

    /// On the receiver.
    init(_ state: ReceiverState, sender: String, link: DeviceLink = .cable, windowed: Bool = false, otherIsOld: Bool = false,
         size: String? = nil, callouts: [Callout] = [], active: Int? = nil, onCallout: ((Int) -> Void)? = nil) {
        look = ODFigureLook(state, windowed: windowed, otherIsOld: otherIsOld)
        (word, isTransmitter, kind, self.link) = (state.word, false, .mac, link)
        (left, right) = (look.isLive ? sender : "other mac", "this mac")
        (self.size, self.callouts, self.active, self.onCallout) = (size, callouts, active, onCallout)
    }

    var body: some View {
        // A render has no motion either: its dashes must fall in the same place each time.
        let runs = look.link == .busy && !reduceMotion && renderTheme == nil
        TimelineView(.animation(paused: !runs)) { time in
            let phase = ODFigureLook.dashPhase(at: time.date.timeIntervalSinceReferenceDate, runs: runs)
            ODDrawing(ODSize.pageWidth, ODSize.figure) { draw($0, phase: phase) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(left) on the left, \(right) on the right." + (word.map { " state: \($0)." } ?? ""))
        .accessibilityAddTraits(.isImage)
        .overlay {
            GeometryReader { space in
                ForEach(callouts, id: \.number) { callout in
                    ODCallout(number: callout.number, active: active == callout.number, label: callout.label,
                              action: onCallout.map { press in { press(callout.number) } })
                        .position(callout.place.centre.applying(.init(scaleX: space.size.width / ODSize.pageWidth, y: space.size.width / ODSize.pageWidth)))
                }
            }
        }
        .background(palette.panel, in: RoundedRectangle(cornerRadius: ODRadius.key))
    }

    private func draw(_ pen: ODPen, phase: CGFloat) {
        let glass = kind.art.screen, tall = min(42, glass.height - 10), top = glass.midY - tall / 2
        let home = CGRect(x: 24, y: 48, width: 128, height: 82)

        pen.mac(CGRect(x: 20, y: 44, width: 136, height: 88), fill: look.left == .picture ? palette.tx : nil,
                look: look.left, here: isTransmitter) { pen in
            guard look.left == .picture else { return }
            switch look.window {
            case .mirrored: pen.window(x: 50, y: 68, w: 76, h: 44, clip: home)
            case .across: pen.window(x: 108, y: 70, w: 70, h: 42, clip: home)
            case .home, .inset: pen.window(x: 60, y: 70, w: 70, h: 42, clip: home)
            }
        }
        let picture = look.right == .picture
        func receiver(_ pen: ODPen) {
            guard picture else { return }
            let mirrored = look.window == .mirrored
            pen.window(x: mirrored ? glass.midX - 38 : glass.minX - 44, y: top, w: mirrored ? 76 : 70, h: tall, clip: glass)
        }
        if kind == .mac {
            pen.mac(kind.art.body, fill: picture ? palette.rx : nil, look: look.right, here: !isTransmitter, content: receiver)
        } else {
            pen.device(kind, fill: picture ? palette.rx : nil, look: look.right, content: receiver)
        }

        if let state = look.link { drawLink(pen, state, phase: phase) }
        if look.link == .bad {
            pen.line(Path(svg: "M196 88l16 16M212 88l-16 16"), stroke: palette.fault, width: 3)
        }
        if look.window == .inset {
            pen.line(Path(x: 264, y: 56, w: 80, h: 58, r: 3), fill: palette.rx)
            pen.line("M264 64h80")
            pen.line(Path(svg: "M344 66v40"), width: 4)
            // Control goes one way: from the transmitter to the receiver.
            if link != .wifi { pen.line("M182 92h42M217 85l7 7l-7 7") }
        }
        if look.sharesInput { pen.pointer(x: 357, y: 82) }
        if look.isLive, let size {
            pen.hair(Path(svg: "M252 14v12M372 14v12M252 20h22M350 20h22"))
            text(pen, size, x: 312, baseline: 24.5, width: 72)
        }
        text(pen, left, x: 88, baseline: 177, width: 160)
        text(pen, right, x: 320, baseline: 177, width: 160)

        for place in callouts.map(\.place) {
            guard var end = place.end else { continue }
            if place == .link, link != .wifi { end.y = 160 }
            pen.hair(Path { $0.move(to: place.centre); $0.addLine(to: end) })
            pen.dot(end)
        }
    }

    private func drawLink(_ pen: ODPen, _ state: ODFigureLook.Link, phase: CGFloat) {
        let stroke = switch state {
        case .open: palette.edge
        case .bad: palette.fault
        case .busy, .solid: palette.ink
        }
        let dash: [CGFloat] = state == .solid ? [] : [4, 4]
        if link == .wifi {
            for wave in ["M182 84q7 10 0 20", "M192 78q11 16 0 32", "M202 72q15 22 0 44", "M212 66q19 28 0 56"] {
                pen.line(Path(svg: wave), stroke: stroke, dash: dash, phase: phase)
            }
        } else {
            let plug = kind.art.plug, end = plug + 1
            pen.line(Path(svg: "M176 144C200 144 190 172 204 172S\(end - 24) 144 \(end) 144"),
                     stroke: stroke, dash: dash, phase: phase)
            pen.plug(x: 166, y: 140)
            pen.plug(x: plug, y: 140)
        }
    }

    /// One centred line. A long name loses its middle, so that two names never meet.
    private func text(_ pen: ODPen, _ words: String, x: CGFloat, baseline: CGFloat, width: CGFloat) {
        func resolve(_ words: String) -> GraphicsContext.ResolvedText {
            pen.context.resolve(Text(words).font(ODType.note.font).foregroundColor(pen.ink))
        }
        let space = CGSize(width: CGFloat.infinity, height: .infinity)
        var line = resolve(words), kept = words.count
        while line.measure(in: space).width > width, kept > 2 {
            kept -= 1
            line = resolve(words.prefix((kept + 1) / 2) + "…" + words.suffix(kept / 2))
        }
        pen.context.draw(line, at: CGPoint(x: x, y: baseline - line.firstBaseline(in: space)), anchor: .top)
    }
}

private extension ODFigure.Callout.Place {
    var centre: CGPoint {
        switch self {
        case .screen: CGPoint(x: 88, y: 18)
        case .link: CGPoint(x: 204, y: 40)
        case .name: CGPoint(x: 252, y: 172)
        case .edge: CGPoint(x: 344, y: 18)
        case .picture: CGPoint(x: 320, y: 18)
        }
    }

    /// Where the line from the number ends. The name needs none: it is next to it.
    var end: CGPoint? {
        switch self {
        case .screen: CGPoint(x: 88, y: 58)
        case .link: CGPoint(x: 204, y: 88)
        case .name: nil
        case .edge: CGPoint(x: 344, y: 74)
        case .picture: CGPoint(x: 320, y: 58)
        }
    }
}
