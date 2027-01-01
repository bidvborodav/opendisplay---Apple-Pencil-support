import Foundation

/// What the options are about.
enum MapPick: Equatable { case me, device(DeviceItem.ID) }

extension TransmitterState {
    /// A press connects, or does what connecting needs first. In every other state it opens the options.
    var connectsOnPress: Bool { [.ready, .denied].contains(self) }

    /// A cable or waves are drawn.
    var hasLink: Bool { ![.idle, .ready, .failed, .denied, .asleep].contains(self) }
}

extension StreamQuality {
    /// What the choice is for.
    var note: String {
        switch self {
        case .best: "sends the most detail the receiver can show. start here."
        case .balanced: "sends fewer pixels, so motion is smoother."
        case .fast: "sends the fewest pixels. use it when wifi stutters."
        }
    }
}

/// A double click counts as one press, for every device, this mac and the strip together.
struct PressGate {
    private static let pause: TimeInterval = 0.4
    private var last = -TimeInterval.infinity

    mutating func accepts(at now: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Bool {
        defer { last = now }
        return now - last >= Self.pause
    }
}

/// The one sentence of page 1. It speaks about the device that needs a person most.
enum ConnectStrip {
    private static let order: [TransmitterState] = [.denied, .failed, .checkDevice, .silent, .sharing]

    /// The first in the list speaks. When it is solved, the next one does.
    static func device(in near: [DeviceItem]) -> DeviceItem? {
        order.lazy.compactMap { state in near.first { $0.state == state } }.first
    }

    /// Nil while there is nothing to do.
    static func line(for near: [DeviceItem]) -> StripLine? {
        if near.isEmpty { return StripLine(.mac, "open OpenDisplay on another mac and choose receiver.") }
        return device(in: near).flatMap { $0.state.strip($0.name.short(), trouble: $0.trouble) }
    }

    /// "2 of 5 connected", from two devices up. For VoiceOver and the menu bar icon: the map shows it.
    static func count(_ devices: [DeviceItem]) -> String? {
        devices.count > 1 ? "\(devices.filter(\.state.isLive).count) of \(devices.count) connected" : nil
    }
}

/// The pages of the map. Each shows five devices, and this mac.
enum ConnectMap {
    static let fit = 5

    /// With more than fit, everything but the ready ones comes first: what is connected, and what needs a person, is never
    /// behind "more". Otherwise nothing changes its place.
    static func order(_ devices: [DeviceItem]) -> [DeviceItem] {
        guard devices.count > fit else { return devices }
        let busy = devices.filter { $0.state != .ready }, ready = devices.filter { $0.state == .ready }
        let first = Set((busy + ready).prefix(fit).map(\.id))
        return devices.filter { first.contains($0.id) } + devices.filter { !first.contains($0.id) }
    }

    /// `ordered`: what `order` returned. `page` counts from 0.
    static func shown(_ ordered: [DeviceItem], page: Int) -> [DeviceItem] { Array(ordered.dropFirst(page * fit).prefix(fit)) }

    static func page(of id: DeviceItem.ID, in ordered: [DeviceItem]) -> Int {
        (ordered.firstIndex { $0.id == id } ?? 0) / fit
    }

    /// The last page there is, when devices left.
    static func clamped(_ page: Int, count: Int) -> Int { min(page, max(0, (count - 1) / fit)) }

    /// The one device to fill with `press`: the first that is ready. None while another one starts, or while a key says what to do.
    static func hint(_ shown: [DeviceItem], of near: [DeviceItem]) -> DeviceItem.ID? {
        if near.contains(where: { $0.trouble == .reopen }) { return nil }
        if let blocked = shown.first(where: { $0.state == .denied }) { return blocked.id }
        return near.contains { $0.state == .starting } ? nil : shown.first { $0.state == .ready }?.id
    }
}
