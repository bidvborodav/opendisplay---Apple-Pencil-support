import CoreGraphics

/// Where a device stands around this mac when there are several.
enum MapPlace: CaseIterable {
    case right, left, above, upperLeft, upperRight, below

    var centre: CGPoint {
        switch self {
        case .right: CGPoint(x: 334, y: 192)
        case .left: CGPoint(x: 74, y: 192)
        case .above: CGPoint(x: 204, y: 60)
        case .upperLeft: CGPoint(x: 74, y: 60)
        case .upperRight: CGPoint(x: 334, y: 60)
        case .below: CGPoint(x: 204, y: 374)
        }
    }

    /// The line from this mac to the device.
    var link: String {
        switch self {
        case .right: "M263 246C280 246 268 172 284 172"
        case .left: "M145 246C128 246 140 172 124 172"
        case .above: "M204 208V116"
        case .upperLeft: "M176 208C176 130 160 72 124 72"
        case .upperRight: "M232 208C232 130 248 72 284 72"
        case .below: "M267 270C304 270 304 354 254 354"
        }
    }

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

extension TransmitterState {
    /// A press moves these on. In every other state it opens the card.
    var waitsForPress: Bool { [.ready, .failed, .denied].contains(self) }
}

/// The one line of help. It speaks about the device that needs a person most.
struct ConnectHelp: Equatable {
    let device: DeviceItem?
    /// Nil when the map says it all.
    let text: String?
    /// The device was let go, and the line still speaks about it.
    let isDismissed: Bool

    /// `devices` in sight, in the order of the map.
    init(_ devices: [DeviceItem], dismissed: String? = nil) {
        let urgent = [TransmitterState.denied, .failed, .checkDevice, .lost, .silent, .recovering, .starting]
            .lazy.compactMap { state in devices.first { $0.state == state } }.first
        let ready = devices.first { $0.id == dismissed && $0.state == .ready }
            ?? devices.prefix(ConnectMap.fit).last { $0.state == .ready }
        device = urgent ?? ready ?? devices.first { $0.state != .asleep } ?? devices.first
        isDismissed = device != nil && device?.id == dismissed && device?.state == .ready
        let live = devices.filter(\.state.isLive)
        guard let device else {
            text = "looking for receivers. open OpenDisplay on another mac and choose receiver."
            return
        }
        let name = device.name
        text = switch device.state {
        case .ready: "\(name) is near. press it to connect."
        case .failed where device.trouble == nil: "the connection did not start. press \(name) to retry."
        case .mirroring where live.allSatisfy { $0.state == .mirroring }: nil
        case _ where live.count > 1 && urgent == nil: "drag a window to any of them."
        // An Android device on usb gets more time to come back.
        default: device.state.say(name, grace: device.kind == .android && device.link == .usb ? 20 : 10,
                                  trouble: device.trouble)
        }
    }

    /// "2 of 5 connected", from two devices up.
    static func count(_ devices: [DeviceItem]) -> String? {
        devices.count > 1 ? "\(devices.filter(\.state.isLive).count) of \(devices.count) connected" : nil
    }
}

enum ConnectMap {
    /// How many devices the map shows at once.
    static let fit = 5

    /// With more than fit, everything but the ready ones comes first: what is connected, and what needs a person, is never
    /// behind "more". Otherwise nothing changes its place.
    static func order(_ devices: [DeviceItem]) -> [DeviceItem] {
        guard devices.count > fit else { return devices }
        let busy = devices.filter { $0.state != .ready }, ready = devices.filter { $0.state == .ready }
        let first = Set((busy + ready).prefix(fit).map(\.id))
        return devices.filter { first.contains($0.id) } + devices.filter { !first.contains($0.id) }
    }
}
