import SwiftUI

/// Draws the parts every figure is made of, in the manual's own coordinates.
struct ODPen {
    let context: GraphicsContext
    let palette: ODPalette
    /// On a blue screen this is `onRole`, in every theme.
    let ink: Color
    /// Of an outline. On a grid that is scaled, it is set so that the line on the screen keeps its width.
    var lineWidth = ODStroke.figure

    init(_ context: GraphicsContext, _ palette: ODPalette, ink: Color? = nil) {
        (self.context, self.palette, self.ink) = (context, palette, ink ?? palette.ink)
    }

    func line(_ path: Path, fill: Color? = nil, stroke: Color? = nil, width: CGFloat? = nil,
              dash: [CGFloat] = [], phase: CGFloat = 0, cap: CGLineCap = .round) {
        if let fill { context.fill(path, with: .color(fill)) }
        context.stroke(path, with: .color(stroke ?? ink),
                       style: StrokeStyle(lineWidth: width ?? lineWidth, lineCap: cap, lineJoin: .round, dash: dash, dashPhase: phase))
    }

    func line(_ svg: String, stroke: Color? = nil, dash: [CGFloat] = []) {
        line(Path(svg: svg), stroke: stroke, dash: dash)
    }

    func hair(_ path: Path, stroke: Color? = nil) { line(path, stroke: stroke, width: 1, cap: .butt) }

    func hair(_ svg: String) { hair(Path(svg: svg)) }

    /// The end of a line from a number.
    func dot(_ at: CGPoint) {
        context.fill(Path(ellipseIn: CGRect(x: at.x - 2, y: at.y - 2, width: 4, height: 4)), with: .color(ink))
    }

    /// The base of a mac: half its width, its top and its height, all to the middle of the line.
    struct Base { let half: CGFloat, top: CGFloat, height: CGFloat }

    /// One mac from the front. `screen` is the lid; the display sits 4 pt inside it. `base` puts the base on whole pixels.
    func mac(_ screen: CGRect, fill: Color? = nil, look: ODFigureLook.Screen = .empty, here: Bool = false, base: Base? = nil,
             content: (ODPen) -> Void = { _ in }) {
        let (x, y, w, h) = (screen.minX, screen.minY, screen.width, screen.height)
        let over = base.map { $0.half - w / 2 } ?? w * 0.075, by = base?.top ?? y + h + 4, bh = base?.height ?? max(4, h * 0.09)
        let part = outline(look)
        if look == .closed {
            line(Path(x: x - over, y: by - bh * 0.9, w: w + over * 2, h: bh * 0.75, r: bh * 0.35), fill: ink)
        } else {
            part(Path(x: x, y: y, w: w, h: h + 4, r: min(7, w * 0.06)), palette.paper)
            let glass = CGRect(x: x + 4, y: y + 4, width: w - 8, height: h - 6)
            part(Path(x: glass.minX, y: glass.minY, w: glass.width, h: glass.height, r: 3), fill)
            if look == .hatched { hatch(glass) }
            content(self)
        }
        part(Path(svg: """
            M\(x - over) \(by)H\(x + w + over)V\(by + bh * 0.4)\
            Q\(x + w + over) \(by + bh) \(x + w + over - bh) \(by + bh)H\(x - over + bh)\
            Q\(x - over) \(by + bh) \(x - over) \(by + bh * 0.4)Z
            """), here ? ink : palette.paper)
    }

    /// A receiver that is not a mac, where the main figure has it. The floor is y = 148.
    func device(_ kind: DeviceKind, fill: Color? = nil, look: ODFigureLook.Screen = .empty,
                content: (ODPen) -> Void = { _ in }) {
        let art = kind.art, part = outline(look)
        if kind == .pc { part(Path(svg: "M313 130v14h-17v4h48v-4h-17v-14z"), palette.paper) }
        part(Path(x: art.body.minX, y: art.body.minY, w: art.body.width, h: art.body.height, r: art.radius), palette.paper)
        let glass = art.screen
        part(Path(x: glass.minX, y: glass.minY, w: glass.width, h: glass.height, r: kind == .iphone ? 6 : 3),
             look == .closed ? ink : fill)
        if kind == .android {
            context.fill(Path(ellipseIn: CGRect(x: 265.9, y: 115.4, width: 3.2, height: 3.2)), with: .color(ink))
        }
        if look == .hatched { hatch(glass) }
        content(self)
    }

    /// The sample window. Always white, as on a real screen.
    func window(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, clip: CGRect) {
        var inside = context
        inside.clip(to: Path(x: clip.minX, y: clip.minY, w: clip.width, h: clip.height, r: 3))
        let pen = ODPen(inside, palette, ink: palette.onRole)
        pen.line(Path(x: x, y: y, w: w, h: h, r: 3), fill: .white, width: 1.25, cap: .butt)
        pen.line(Path(svg: "M\(x) \(y + 9)h\(w)"), width: 1.25, cap: .butt)
        pen.line(Path(svg: "M\(x + 8) \(y + 19)h\(w - 26)M\(x + 8) \(y + 27)h\(w - 16)M\(x + 8) \(y + 35)h\(w - 36)"),
                 width: 1.25, cap: .butt)
    }

    static let pointer = "l0 17l4.4 -4l3 6.6l3.2 -1.5l-3 -6.4l5.8 -.4z"

    func pointer(x: CGFloat, y: CGFloat) {
        line(Path(svg: "M\(x) \(y)" + Self.pointer), fill: palette.onRole, stroke: .white, cap: .butt)
    }

    func plug(x: CGFloat, y: CGFloat, w: CGFloat = 11, new: Bool = false) {
        line(Path(x: x, y: y, w: w, h: 8, r: 1.5), fill: new ? palette.press : palette.paper, cap: .butt)
    }

    private func hatch(_ box: CGRect) {
        let (x, y, w, h) = (box.minX, box.minY, box.width, box.height)
        for i in 0..<9 {
            let t = (w + h) / 9 * (CGFloat(i) + 0.5)
            var path = Path()
            path.move(to: CGPoint(x: x + min(t, w), y: y + max(0, t - w)))
            path.addLine(to: CGPoint(x: x + max(0, t - h), y: y + min(t, h)))
            hair(path, stroke: palette.edge)
        }
    }

    /// The outline of a part that is not there is dashed.
    private func outline(_ look: ODFigureLook.Screen) -> (Path, Color?) -> Void {
        look == .absent
            ? { line($0, fill: $1, stroke: palette.edge, dash: ODStroke.absentDash) }
            : { line($0, fill: $1) }
    }
}

extension DeviceKind {
    /// The body and the display. The floor is y = 148.
    var art: (body: CGRect, radius: CGFloat, screen: CGRect) {
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }
        return switch self {
        case .mac: (box(252, 44, 136, 88), 7, box(256, 48, 128, 82))
        case .ipad: (box(258, 54, 124, 94), 9, box(266, 62, 108, 78))
        case .iphone: (box(262, 92, 116, 56), 11, box(267, 97, 106, 46))
        case .android: (box(262, 86, 116, 62), 8, box(273, 91, 100, 52))
        case .pc: (box(256, 44, 128, 86), 4, box(260, 48, 120, 74))
        }
    }
}

/// A drawing on its own grid, scaled to the width it gets.
struct ODDrawing: View {
    let origin: CGPoint
    let size: CGSize
    /// The width of an outline on the screen, whatever the size of the drawing. Nil scales it too.
    let line: CGFloat?
    let draw: (ODPen) -> Void
    @Environment(\.odPalette) private var palette

    init(_ width: CGFloat, _ height: CGFloat, origin: CGPoint = .zero, line: CGFloat? = nil, draw: @escaping (ODPen) -> Void) {
        (self.origin, size, self.line, self.draw) = (origin, CGSize(width: width, height: height), line, draw)
    }

    var body: some View {
        Canvas { context, space in
            let scale = space.width / size.width
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -origin.x, y: -origin.y)
            var pen = ODPen(context, palette)
            if let line { pen.lineWidth = line / scale }
            draw(pen)
        }
        .aspectRatio(size, contentMode: .fit)
    }
}
