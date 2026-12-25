import SwiftUI

extension Animation {
    /// The manual's one spring: no bounce, and it can turn back at any moment.
    static let od = Animation.spring(response: 0.32, dampingFraction: 1)
}

/// This mac and the devices near it. Each device is a button.
struct DeviceMap: View {
    let devices: [DeviceItem]
    let selected: String?
    /// The device the help line asks to press. Its screen is filled with `press`.
    let hint: String?
    let onPress: (DeviceItem) -> Void
    @State private var first = 0
    @Environment(\.odPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let pair = CGPoint(x: 304, y: 156)

    var body: some View {
        let start = first < devices.count ? first : 0
        let shown = Array(devices.dropFirst(start).prefix(ConnectMap.fit))
        let places = MapPlace.places(for: shown)
        let one = devices.count == 1
        let block = devices.first { $0.state == .denied }
        let home: (centre: CGPoint, width: CGFloat) = switch devices.count {
        case 0: (CGPoint(x: 204, y: 158), 150)
        case 1: (CGPoint(x: 104, y: 146), 150)
        default: (CGPoint(x: 204, y: 251), 122)
        }
        let high: CGFloat = !one && places.values.contains(.below) ? ODSize.tallMap : ODSize.map

        ZStack(alignment: .topLeading) {
            ForEach(shown.filter { !$0.state.waitsForPress && $0.state != .asleep }) { device in
                MapLink(device: device, path: one ? Self.pairLink(home.centre, home.width, device.kind) : places[device.id]!.link)
                    // A line belongs to its two ends: a new one appears when they are there.
                    .id("\(device.id) \(one ? "pair" : places[device.id]!.link)")
                    // Its own animation would run with Reduce Motion too.
                    .transition(reduceMotion ? .identity
                        : .asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.15).delay(0.2)), removal: .identity))
            }
            VStack(spacing: 0) {
                ODDrawing(164, 108, origin: CGPoint(x: -14, y: -3)) { pen in
                    pen.mac(CGRect(x: 0, y: 0, width: 136, height: 88), fill: block == nil ? palette.tx : nil, look: block == nil ? .empty : .hatched, here: true) { pen in
                        guard one, let device = shown.first, device.state.isLive else { return }
                        let mirrors = device.state == .mirroring
                        pen.window(x: mirrors ? 30 : 88, y: 24, w: mirrors ? 76 : 70, h: 42,
                                   clip: CGRect(x: 4, y: 4, width: 128, height: 82))
                    }
                }
                .frame(width: home.width)
                Text("this mac").od(.note).foregroundStyle(palette.ink)
            }
            .fixedSize()
            // Below the name, so this mac stays where it is.
            .overlay(alignment: .bottom) {
                if let block {
                    ODStateMark(.denied, trouble: block.trouble, small: true).frame(height: 0, alignment: .top).offset(y: -4)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(block.map { "this mac, \($0.state.word($0.trouble))" } ?? "this mac")
            .accessibilityAddTraits(.isStaticText)
            .position(home.centre)
            ForEach(shown) { device in
                let centre = one ? Self.pair : places[device.id]!.centre
                MapDevice(device: device, width: one ? 150 : 92, isPair: one, isHinted: hint == device.id,
                          isSelected: selected == device.id) { onPress(device) }
                    .position(centre)
                    // A placed view fills the map, so it has to grow from its own centre.
                    .transition(.scale(scale: 0.7, anchor: UnitPoint(x: centre.x / ODSize.pageWidth, y: centre.y / high)).combined(with: .opacity))
            }
        }
        .frame(width: ODSize.pageWidth, height: high)
        .overlay(alignment: .bottomTrailing) {
            if devices.count > ConnectMap.fit {
                let left = devices.count - start - shown.count
                ODKey(left > 0 ? "\(left) more" : "back") { first = left > 0 ? start + ConnectMap.fit : 0 }.padding(ODSpace.s2)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("devices")
        // Outside the group: the rings reach past the map, and would stretch
        // the group over the keys below it, also where they are clipped.
        .background {
            palette.panel
            rings.position(x: home.centre.x, y: home.centre.y - 9).allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: ODRadius.key))
        .animation(reduceMotion ? nil : .od, value: shown.map { "\($0.id) \(places[$0.id]!)" })
    }

    /// They say that more can join, and fade as the map fills.
    private var rings: some View {
        ZStack {
            ForEach([200, 300, 400], id: \.self) {
                Circle().stroke(palette.edge, style: StrokeStyle(lineWidth: ODStroke.hair, dash: [2, 7])).frame(width: CGFloat($0), height: CGFloat($0))
            }
        }
        .opacity(devices.count < 2 ? 1 : devices.count < ConnectMap.fit ? 0.45 : 0)
        .accessibilityHidden(true)
    }

    private static func pairLink(_ home: CGPoint, _ width: CGFloat, _ kind: DeviceKind) -> String {
        let foot = home.y - 9 + width * 0.26, a = home.x + width * 0.476
        // Where the cable goes in: the base of a mac, the foot of a PC, the edge of the others.
        let b = kind == .mac ? pair.x - 150 * 0.476
            : pair.x - 75 + ((kind == .pc ? 296 : kind.art.body.minX) - 238) * 150 / 164
        let m = (a + b) / 2
        return "M\(a) \(foot)C\(a + 20) \(foot) \(m - 14) \(foot + 28) \(m) \(foot + 28)S\(b - 20) \(foot) \(b) \(foot)"
    }
}

/// Solid for a cable, dotted for wifi. Runs while the connection starts.
private struct MapLink: View {
    let device: DeviceItem
    let path: String
    @Environment(\.odPalette) private var palette
    @Environment(\.odTheme) private var renderTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let busy = [.starting, .lost, .recovering].contains(device.state), air = device.link == .wifi
        let runs = busy && !reduceMotion && renderTheme == nil
        let dash: [CGFloat] = air ? [0.1, 6] : busy || device.state == .checkDevice ? [4, 4] : []
        TimelineView(.animation(paused: !runs)) { time in
            let phase = ODFigureLook.dashPhase(at: time.date.timeIntervalSinceReferenceDate, runs: runs, distance: air ? 12.2 : 16)
            Path(svg: path).stroke([.silent, .checkDevice].contains(device.state) ? palette.edge : palette.ink,
                                   style: StrokeStyle(lineWidth: air ? ODStroke.mark : ODStroke.figure, lineCap: .round, dash: dash, dashPhase: phase))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MapDevice: View {
    let device: DeviceItem
    let width: CGFloat
    let isPair: Bool
    let isHinted: Bool
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text(device.name).od(.note, medium: true)
                    .lineLimit(1).truncationMode(.middle)
                    .foregroundStyle(palette.ink)
                ODStateMark(device.state.onDevice, small: true)
            }
        }
        .buttonStyle(Style(art: art.frame(width: width), width: width, isSelected: isSelected))
        .modifier(ODFocusable())
        .help(device.link.words)
        .accessibilityLabel("\(device.name), \(device.state.onDevice.word). \(action(for: device.state))")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func action(for state: TransmitterState) -> String {
        switch state {
        case .ready: "connect"
        case .failed: "retry"
        case .denied where device.trouble == .reopen: "reopen OpenDisplay"
        case .denied where device.trouble == .notRecognised: "open page 3"
        case .denied: "turn on screen recording"
        default: "show its controls"
        }
    }

    private var art: some View {
        let live = device.state.isLive
        let fill = isHinted ? palette.press : live ? palette.rx : nil
        let look: ODFigureLook.Screen = switch device.state {
        case .asleep: .closed
        case .starting, .lost, .recovering, .failed: .hatched
        default: .empty
        }
        func window(_ pen: ODPen, on glass: CGRect) {
            guard isPair, live else { return }
            let mirrors = device.state == .mirroring, tall = min(42, glass.height - 10)
            pen.window(x: mirrors ? glass.midX - 38 : glass.minX - 26, y: glass.midY - tall / 2,
                       w: mirrors ? 76 : 70, h: tall, clip: glass)
        }
        return device.kind == .mac
            ? ODDrawing(164, 108, origin: CGPoint(x: -14, y: -3)) {
                $0.mac(CGRect(x: 0, y: 0, width: 136, height: 88), fill: fill, look: look) {
                    window($0, on: CGRect(x: 4, y: 4, width: 128, height: 82))
                }
            }
            : ODDrawing(164, 109, origin: CGPoint(x: 238, y: 41)) {
                $0.device(device.kind, fill: fill, look: look) { window($0, on: device.kind.art.screen) }
            }
    }

    private struct Style<Art: View>: ButtonStyle {
        let art: Art
        let width: CGFloat
        let isSelected: Bool

        func makeBody(configuration: Configuration) -> some View {
            Plate(art: art.scaleEffect(configuration.isPressed ? 0.96 : 1), width: width,
                  isSelected: isSelected, label: configuration.label)
        }
    }

    private struct Plate<Art: View, Label: View>: View {
        /// Room beside the drawing, for a long name.
        private static var around: CGFloat { 22 }
        let art: Art
        let width: CGFloat
        let isSelected: Bool
        let label: Label
        @State private var hovers = false
        @Environment(\.odPalette) private var palette

        var body: some View {
            VStack(spacing: 0) { art; label }
                .frame(width: width + Self.around)
                .padding(.vertical, ODSpace.s1)
                .padding(ODStroke.hair)
                .fixedSize()
                .background(isSelected ? palette.paper : .clear, in: RoundedRectangle(cornerRadius: ODRadius.key))
                .overlay {
                    RoundedRectangle(cornerRadius: ODRadius.key)
                        .strokeBorder(isSelected ? palette.ink : hovers ? palette.edge : .clear, lineWidth: ODStroke.hair)
                }
                .contentShape(Rectangle())
                .onHover { hovers = $0 }
        }
    }
}
