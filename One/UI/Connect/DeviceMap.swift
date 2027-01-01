import SwiftUI

extension Animation {
    /// The manual's one spring: no bounce, and it can turn back at any moment.
    static let od = Animation.spring(response: 0.32, dampingFraction: 1)
}

/// This mac and the devices near it. Each one is a button.
struct DeviceMap: View {
    /// On this page of the map, and all of them.
    let shown: [DeviceItem], near: [DeviceItem]
    let picked: MapPick?
    /// Its screen is filled with `press`.
    let hint: DeviceItem.ID?
    let numbers: [MapNumber]
    let active: Int?
    let press: (DeviceItem) -> Void
    let pressMe: () -> Void
    @State private var over: MapPick?
    @Environment(\.odPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout = MapLayout(near.count), places = MapPlace.places(for: shown)
        let block = near.first { $0.state == .denied }, myFrame = layout.myFrame(isBlocked: block != nil)
        let high = layout == .many && places.values.contains(.below) ? ODSize.tallMap : ODSize.map
        ZStack(alignment: .topLeading) {
            MapFrame(frame: myFrame, look: look(.me))
            ForEach(shown) { MapFrame(frame: layout.frame(at: places[$0.id]!), look: look(.device($0.id))) }
            ForEach(shown.filter(\.state.hasLink)) { device in
                MapLink(device: device, place: places[device.id]!, layout: layout)
                    // A line belongs to its two ends: a new one appears when they are there.
                    .id("\(device.id) \(layout) \(places[device.id]!)")
                    // Its own animation would run with Reduce Motion too.
                    .transition(reduceMotion ? .identity
                        : .asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.15).delay(0.2)), removal: .identity))
            }
            MapSpot(frame: myFrame, top: layout.myTop - myFrame.minY, look: look(.me), onHover: { hover(.me, $0) }, action: pressMe) {
                MapMac(layout: layout, alone: layout == .pair ? shown.first : nil, isBlocked: block != nil)
            } words: {
                MapName(name: "this mac", opens: true, look: look(.me))
                if let block { ODStateMark(.denied, trouble: block.trouble, small: true) }
            }
            .accessibilityLabel(["this mac", block.map { $0.state.word($0.trouble) }].compactMap { $0 }.joined(separator: ", ") + ". show its options")
            .position(x: myFrame.midX, y: myFrame.midY)
            ForEach(shown) { device in
                let place = places[device.id]!, frame = layout.frame(at: place), state = device.state.onDevice
                MapSpot(frame: frame, top: layout.top(at: place) - frame.minY, look: look(.device(device.id)),
                        onHover: { hover(.device(device.id), $0) }, action: { press(device) }) {
                    MapDevice(device: device, layout: layout, isHinted: hint == device.id)
                } words: {
                    MapName(name: device.name.short(layout == .many ? 12 : 24), medium: true, opens: !device.state.connectsOnPress,
                            look: look(.device(device.id)))
                    ODStateMark(state, small: true)
                }
                .help("\(device.name), \(device.link.words)")
                .accessibilityLabel("\(device.name), \(state.word). \(Self.job(of: device))")
                .position(x: frame.midX, y: frame.midY)
                // A placed view fills the map, so it has to grow from its own centre.
                .transition(.scale(scale: 0.7, anchor: UnitPoint(x: frame.midX / ODSize.pageWidth, y: frame.midY / high)).combined(with: .opacity))
            }
            MapNumbers(numbers: numbers, active: active)
        }
        .frame(width: ODSize.pageWidth, height: high)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("devices")
        // Outside the group: the rings reach past the map, and would stretch the group over the keys below it.
        .background { MapRings(centre: CGPoint(x: layout.home.x, y: layout.home.y - 9), isFaint: layout == .many) }
        .animation(reduceMotion ? nil : .od, value: shown.map { "\($0.id) \(places[$0.id]!)" })
    }

    private func look(_ part: MapPick) -> MapFrame.Look { picked == part ? .on : over == part ? .over : .off }

    private func hover(_ part: MapPick, _ isOver: Bool) {
        if isOver { over = part } else if over == part { over = nil }
    }

    private static func job(of device: DeviceItem) -> String {
        switch device.state {
        case .ready: "connect"
        case .denied where device.trouble == .reopen: "reopen OpenDisplay"
        case .denied where device.trouble == .notRecognised: "show what to do"
        case .denied: "allow screen recording"
        default: "show its options"
        }
    }
}

private extension ODPen.Base {
    /// From pixels on the map to the grid of the drawing, which is 164 wide and starts 3 above the lid.
    init(pixels half: CGFloat, _ top: CGFloat, _ height: CGFloat, width: CGFloat) {
        let scale = width / 164
        self.init(half: half / scale, top: top / scale - 3, height: height / scale)
    }
}

/// A drawing is a whole number of pixels high, and its base stands on whole and half ones. So the black mac and the white one
/// have the same edges.
private struct MapGrid {
    let width: CGFloat, height: CGFloat, base: ODPen.Base, line: CGFloat

    private init(_ width: CGFloat, _ height: CGFloat, _ half: CGFloat, _ top: CGFloat, _ base: CGFloat, line: CGFloat) {
        (self.width, self.height, self.line) = (width, height, line)
        self.base = .init(pixels: half, top, base, width: width)
    }

    static let pair = MapGrid(150, 98, 71.75, 86.75, 7, line: ODStroke.figure)
    static let me = MapGrid(122, 80, 58, 70.5, 6, line: ODStroke.hair)
    static let near = MapGrid(92, 60, 44, 53.5, 4, line: ODStroke.hair)

    func drawing(origin: CGPoint, draw: @escaping (ODPen) -> Void) -> some View {
        ODDrawing(164, height * 164 / width, origin: origin, line: line, draw: draw).frame(width: width, height: height)
    }
}

/// This mac.
private struct MapMac: View {
    let layout: MapLayout
    /// The one device near, when there is just one.
    let alone: DeviceItem?
    let isBlocked: Bool

    var body: some View {
        let grid = layout == .many ? MapGrid.me : .pair
        grid.drawing(origin: CGPoint(x: -14, y: -3)) { pen in
            pen.mac(CGRect(x: 0, y: 0, width: 136, height: 88), fill: isBlocked ? nil : pen.palette.tx, look: isBlocked ? .hatched : .empty,
                    here: true, base: grid.base) { pen in
                // The window crosses from screen to screen.
                guard let alone, alone.state.isLive else { return }
                let mirrors = alone.state == .mirroring
                pen.window(x: mirrors ? 30 : 88, y: 24, w: mirrors ? 76 : 70, h: 42, clip: CGRect(x: 4, y: 4, width: 128, height: 82))
            }
        }
    }
}

private struct MapDevice: View {
    let device: DeviceItem, layout: MapLayout, isHinted: Bool

    var body: some View {
        let grid = layout == .many ? MapGrid.near : .pair, live = device.state.isLive
        let look: ODFigureLook.Screen = switch device.state {
        case .asleep: .closed
        case .starting, .lost, .recovering, .failed: .hatched
        default: .empty
        }
        func window(_ pen: ODPen, on glass: CGRect) {
            guard layout == .pair, live else { return }
            let mirrors = device.state == .mirroring, tall = min(42, glass.height - 10)
            pen.window(x: mirrors ? glass.midX - 38 : glass.minX - 26, y: glass.midY - tall / 2, w: mirrors ? 76 : 70, h: tall, clip: glass)
        }
        func fill(_ pen: ODPen) -> Color? { isHinted ? pen.palette.press : live ? pen.palette.rx : nil }
        return Group {
            if device.kind == .mac {
                grid.drawing(origin: CGPoint(x: -14, y: -3)) { pen in
                    pen.mac(CGRect(x: 0, y: 0, width: 136, height: 88), fill: fill(pen), look: look, base: grid.base) {
                        window($0, on: CGRect(x: 4, y: 4, width: 128, height: 82))
                    }
                }
            } else {
                grid.drawing(origin: CGPoint(x: 238, y: 41)) { pen in
                    pen.device(device.kind, fill: fill(pen), look: look) { window($0, on: device.kind.art.screen) }
                }
            }
        }
    }
}

/// A line for a cable, waves for wifi. Runs while the connection starts.
private struct MapLink: View {
    let device: DeviceItem, place: MapPlace, layout: MapLayout
    @Environment(\.odPalette) private var palette
    @Environment(\.odTheme) private var renderTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let busy = [.starting, .lost, .recovering].contains(device.state), air = device.link == .wifi
        let runs = busy && !reduceMotion && renderTheme == nil
        let dash: [CGFloat] = busy ? air ? [2, 3] : [4, 4] : device.state == .checkDevice ? [4, 4] : []
        let ink = [.silent, .checkDevice].contains(device.state) ? palette.edge : palette.ink
        let cable = air ? nil : MapDrawing.cable(device.kind, at: place, layout)
        let line = Path(svg: cable?.line ?? MapDrawing.waves(device.kind, at: place, layout))
        ZStack {
            TimelineView(.animation(paused: !runs)) { time in
                let phase = ODFigureLook.dashPhase(at: time.date.timeIntervalSinceReferenceDate, runs: runs, distance: air ? 15 : 16)
                line.stroke(ink, style: StrokeStyle(lineWidth: layout == .many ? ODStroke.hair : ODStroke.figure, lineCap: air ? .round : .butt,
                                                    lineJoin: .round, dash: dash, dashPhase: phase))
            }
            if let cable { Path(svg: cable.plugs).fill(ink) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MapNumbers: View {
    let numbers: [MapNumber], active: Int?
    @Environment(\.odPalette) private var palette

    var body: some View {
        ZStack {
            ForEach(numbers, id: \.number) { number in
                Path(svg: number.line).stroke(palette.ink, lineWidth: ODStroke.hair)
                Path { for end in number.ends { $0.addEllipse(in: CGRect(centre: end, width: 4, height: 4)) } }.fill(palette.ink)
                ODCallout(number: number.number, active: active == number.number).position(number.centre)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
