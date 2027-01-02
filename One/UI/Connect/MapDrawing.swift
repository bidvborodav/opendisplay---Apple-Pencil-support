import CoreGraphics

/// Where a device stands around this mac when there are several. All numbers are points on the map, 408 by 316.
enum MapPlace: CaseIterable {
    case right, left, above, upperLeft, upperRight, below

    var centre: CGPoint {
        switch self {
        case .right: CGPoint(x: 346, y: 192)
        case .left: CGPoint(x: 62, y: 192)
        case .above: CGPoint(x: 204, y: 60)
        case .upperLeft: CGPoint(x: 62, y: 60)
        case .upperRight: CGPoint(x: 346, y: 60)
        // A row of its own. The map grows by it.
        case .below: CGPoint(x: 204, y: 374)
        }
    }

    /// There is room for a number only beside this mac.
    var isBeside: Bool { self == .right || self == .left }
    fileprivate var isRight: Bool { self == .right || self == .upperRight }

    private static let free: [MapPlace] = [.right, .left, .above, .upperLeft, .upperRight]

    private static func order(_ side: DisplayArrangement.Side?) -> [MapPlace] {
        switch side {
        case .right: [.right, .upperRight] + free
        case .left: [.left, .upperLeft] + free
        case .above: [.above, .upperLeft, .upperRight] + free
        case .below: [.below] + free
        case nil: free
        }
    }

    /// Saved sides come first. A new device takes the first free place, and
    /// never the one below: only the person puts a display there.
    static func places(for devices: [DeviceItem]) -> [String: MapPlace] {
        var taken: [String: MapPlace] = [:]
        for device in devices.filter({ $0.side != nil }) + devices.filter({ $0.side == nil }) {
            taken[device.id] = order(device.side).first { !taken.values.contains($0) }
        }
        return taken
    }
}

/// How far the map stands under the top of the page. Open options cover its foot, so it goes up.
enum MapLift {
    /// `asks`: the options of this mac have a row for a missing permission.
    static func top(_ pick: MapPick?, places: [String: MapPlace], isMany: Bool, asks: Bool) -> CGFloat {
        let hasBelow = isMany && places.values.contains(.below)
        // Three rows do not fit above the options. Then the one below is covered, unless it is the one that is open.
        let showsBelow = hasBelow && !places.values.contains { [.above, .upperLeft, .upperRight].contains($0) }
        switch pick {
        case nil: return hasBelow ? 74 : 118
        case .me where asks && isMany: return -64
        case .me: return showsBelow ? -97 : 16
        case .device(let id): return showsBelow || isMany && places[id] == .below ? -64 : 16
        }
    }
}

/// How this mac and the devices stand: alone, side by side, or as a map.
enum MapLayout: Equatable {
    case alone, pair, many

    init(_ count: Int) { self = count == 0 ? .alone : count == 1 ? .pair : .many }

    /// The middle of this mac. The rings are drawn around it.
    var home: CGPoint {
        switch self {
        case .alone: CGPoint(x: 204, y: 158)
        case .pair: CGPoint(x: 104, y: 146)
        case .many: CGPoint(x: 204, y: 251)
        }
    }

    /// Where the drawing of this mac starts. Its name and its state stand below it.
    var myTop: CGFloat { self == .alone ? 100 : self == .pair ? 88 : 202 }

    /// The frame of this mac. Among several it is low, and grows for the state of a missing permission.
    func myFrame(isBlocked: Bool = false) -> CGRect {
        switch self {
        case .alone: return CGRect(centre: CGPoint(x: 204, y: 158), width: 168, height: 134)
        case .pair: return CGRect(centre: CGPoint(x: 104, y: 155), width: 168, height: 150)
        case .many:
            var frame = CGRect(centre: CGPoint(x: 204, y: 251), width: 146, height: 110)
            if isBlocked { frame.size.height += 16 }
            return frame
        }
    }

    static let other = CGPoint(x: 304, y: 155)

    func top(at place: MapPlace) -> CGFloat { self == .many ? place.centre.y - 48 : 88 }

    func frame(at place: MapPlace) -> CGRect {
        self == .many ? CGRect(centre: place.centre, width: 112, height: 110) : CGRect(centre: Self.other, width: 168, height: 150)
    }
}

extension CGRect {
    init(centre: CGPoint, width: CGFloat, height: CGFloat) {
        self.init(x: centre.x - width / 2, y: centre.y - height / 2, width: width, height: height)
    }
}

/// A cable with its plugs, as path data.
struct MapCable: Equatable {
    let line: String, plugs: String

    /// A plug is solid and has no outline. It starts behind the edge of its device, which lies over it, so a rounded corner
    /// leaves no gap. `way` is 1 to the right and -1 to the left.
    static func plug(_ edge: CGFloat, _ way: CGFloat, _ y: CGFloat, out: CGFloat, behind: CGFloat, height: CGFloat) -> String {
        let a = edge - way * behind, b = edge + way * out, t = height / 2
        return "M\(a) \(y - t)H\(b - way)Q\(b) \(y - t) \(b) \(y - t + 1)V\(y + t - 1)Q\(b) \(y + t) \(b - way) \(y + t)H\(a)Z"
    }
}

/// A number on the drawing, for the row that has the same one.
struct MapNumber: Equatable {
    enum Part { case mode, quality, size }
    let number: Int
    let centre: CGPoint
    let line: String
    let ends: [CGPoint]
}

enum MapDrawing {
    /// This mac's own port: the side of its base.
    private static let myPort = CGPoint(x: 176.5, y: 178.25), myPortMany = CGPoint(x: 145.5, y: 275.5)

    /// The port of a device: how far its side is from its centre. With one device `y` is the height on the map, with several
    /// it counts from the centre.
    private static func port(_ kind: DeviceKind, _ layout: MapLayout) -> CGPoint {
        let many = layout == .many
        return switch kind {
        case .mac: many ? CGPoint(x: 44.5, y: 7.5) : CGPoint(x: 72.5, y: 178.25)
        case .ipad: many ? CGPoint(x: 35.5, y: -14.5) : CGPoint(x: 57.5, y: 142.75)
        case .iphone: many ? CGPoint(x: 33, y: -3.5) : CGPoint(x: 54, y: 160.25)
        case .android: many ? CGPoint(x: 33, y: -5.5) : CGPoint(x: 54, y: 157.25)
        case .pc: many ? CGPoint(x: 36.5, y: -22.5) : CGPoint(x: 59.5, y: 130.25)
        }
    }

    // MARK: Cables

    /// It leaves one plug level and enters the next one level. One from above drops straight past the name of its device, in a
    /// lane of its own, and ends behind the lid of this mac. One from below starts behind the base.
    static func cable(_ kind: DeviceKind, at place: MapPlace, _ layout: MapLayout) -> MapCable {
        let port = port(kind, layout)
        guard layout == .many else {
            let b = MapLayout.other.x - port.x, y = port.y, m = (myPort.x + b) / 2
            func plug(_ x: CGFloat, _ way: CGFloat, _ y: CGFloat) -> String { MapCable.plug(x, way, y, out: 8, behind: 4, height: 4.5) }
            return MapCable(line: "M\(myPort.x) \(myPort.y)H186.5C\(m - 6) \(myPort.y) \(m - 12) 206.25 \(m) 206.25S\(m + 6) \(y) \(b - 10) \(y)H\(b)",
                            plugs: plug(myPort.x, 1, myPort.y) + plug(b, -1, y))
        }
        let right = place.isRight, y = place.centre.y + port.y
        // Drawn on the left. The right side is its mirror.
        func x(_ left: CGFloat) -> CGFloat { right ? 408 - left : left }
        let e = x(place.centre.x) + port.x, a = e + 8
        let plug = MapCable.plug(x(e), right ? -1 : 1, y, out: 6, behind: 3, height: 3)
        switch place {
        case .below:
            return MapCable(line: "M256 276C256 312 292 \(y) \(a) \(y)H\(e)", plugs: plug)
        case .above:
            let lane = max(256, a + 8)
            return MapCable(line: "M\(e) \(y)H\(a)C\(lane - 2) \(y) \(lane) \(y + 12) \(lane) 100C\(lane) 140 216 165 216 216", plugs: plug)
        case .left, .right:
            return MapCable(line: "M\(x(e)) \(y)H\(x(a))C\(x(a + 44)) \(y) \(x(94)) \(myPortMany.y) \(x(138)) \(myPortMany.y)H\(x(myPortMany.x))",
                            plugs: plug + MapCable.plug(x(myPortMany.x), right ? 1 : -1, myPortMany.y, out: 6, behind: 3, height: 4))
        case .upperLeft, .upperRight:
            return MapCable(line: "M\(x(e)) \(y)H\(x(a))C\(x(122)) \(y) \(x(124)) \(y + 12) \(x(124)) 100C\(x(124)) 140 \(x(164)) 165 \(x(164)) 216",
                            plugs: plug)
        }
    }

    // MARK: Wifi

    /// Where the waves start, and the way they go. Beside a mac they stand at the middle of its screen.
    private static func waveStart(_ kind: DeviceKind, at place: MapPlace) -> (x: CGFloat, y: CGFloat, way: CGFloat) {
        let port = port(kind, .many), way: CGFloat = place.isRight ? -1 : 1, mac = kind == .mac
        return (place.centre.x + way * (port.x - (mac ? 5 : 0)), place.centre.y + port.y - (mac ? 24 : 0), way)
    }

    /// Wifi is no cable, so it has no route: three waves where a plug would be, or between the two when there is one device.
    static func waves(_ kind: DeviceKind, at place: MapPlace, _ layout: MapLayout) -> String {
        guard layout == .many else { return "M193 121q7 10 0 20M201 114q11 17 0 34M209 108q14 23 0 46" }
        let (x, y, way) = waveStart(kind, at: place)
        return [(6, 4), (11, 7), (16, 10)].map { (out: CGFloat, half: CGFloat) in
            "M\(x + way * out) \(y - half)q\(way * half * 0.7) \(half) 0 \(2 * half)"
        }.joined()
    }

    // MARK: Numbers

    /// The numbers of the open options. They need a picture to point at, or one that is being built. The rows ask here too, so a
    /// number never stands alone.
    static func numbers(_ pick: MapPick?, shown: [DeviceItem], near: [DeviceItem], extends: Bool) -> [MapNumber.Part: MapNumber] {
        let layout = MapLayout(near.count), places = MapPlace.places(for: shown)
        func sends(_ device: DeviceItem) -> Bool { device.state.isLive || device.state == .starting }
        switch pick {
        case nil: return [:]
        case .me:
            guard near.contains(where: sends) else { return [:] }
            if layout == .pair, let device = shown.first { return pairNumbers(device) }
            let beside = shown.filter { sends($0) && places[$0.id]?.isBeside == true }
            var all = [MapNumber.Part.mode: MapNumber(number: 1, centre: CGPoint(x: 204, y: 156), line: "M204 166V226", ends: [CGPoint(x: 204, y: 226)])]
            if let device = beside.first(where: { $0.link != .wifi }) ?? beside.first { all[.quality] = quality(device, at: places[device.id]!) }
            return all
        case .device(let id):
            guard extends, let device = shown.first(where: { $0.id == id }), device.state.isLive, let place = places[id] else { return [:] }
            if layout == .pair {
                return [.size: MapNumber(number: 1, centre: CGPoint(x: 304, y: 40), line: "M304 50V118", ends: [CGPoint(x: 304, y: 118)])]
            }
            guard place.isBeside else { return [:] }
            let low: CGFloat = [.iphone, .android].contains(device.kind) ? 186 : 170, x: CGFloat = place == .right ? 334 : 74
            return [.size: MapNumber(number: 1, centre: CGPoint(x: place == .right ? 258 : 150, y: 156),
                                     line: "M\(place == .right ? 268 : 140) 156H\(x)V\(low)", ends: [CGPoint(x: x, y: low)])]
        }
    }

    private static func pairNumbers(_ device: DeviceItem) -> [MapNumber.Part: MapNumber] {
        let air = device.link == .wifi
        // The lowest spot of the cable, or the waves.
        let end = air ? CGPoint(x: 204, y: 151) : CGPoint(x: (myPort.x + MapLayout.other.x - port(device.kind, .pair).x) / 2, y: 206.25)
        return [.mode: MapNumber(number: 1, centre: CGPoint(x: 204, y: 40), line: "M194 40H104V118M214 40H304V118",
                                 ends: [CGPoint(x: 104, y: 118), CGPoint(x: 304, y: 118)]),
                .quality: MapNumber(number: 2, centre: CGPoint(x: end.x, y: 238), line: "M\(end.x) 228V\(end.y)", ends: [end])]
    }

    private static func quality(_ device: DeviceItem, at place: MapPlace) -> MapNumber {
        if device.link == .wifi {
            let (start, y, way) = waveStart(device.kind, at: place), x = start + way * 19.5
            return MapNumber(number: 2, centre: CGPoint(x: x, y: y + 40), line: "M\(x) \(y + 30)V\(y)", ends: [CGPoint(x: x, y: y)])
        }
        // The spot of the cable at the height of the number. The curve only falls, so halving finds it.
        let level: CGFloat = 262, port = port(device.kind, .many), a = MapPlace.left.centre.x + port.x + 8, y = MapPlace.left.centre.y + port.y
        var low: CGFloat = 0, high: CGFloat = 1
        for _ in 0..<20 {
            let t = (low + high) / 2
            if y + (myPortMany.y - y) * (3 * t * t - 2 * t * t * t) < level { low = t } else { high = t }
        }
        let t = low, q = 1 - t
        let left = ((a * q * q * q + 3 * (a + 44) * t * q * q + 3 * 94 * t * t * q + 138 * t * t * t) * 10).rounded() / 10
        let right = place == .right, x = right ? 408 - left : left
        return MapNumber(number: 2, centre: CGPoint(x: right ? 318 : 90, y: level), line: "M\(right ? 308 : 100) \(level)H\(x)", ends: [CGPoint(x: x, y: level)])
    }
}
