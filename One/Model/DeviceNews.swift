import Foundation

/// What VoiceOver says when a device changes, whichever page is open.
struct DeviceNews {
    private var last: [DeviceItem] = []
    private var met: Set<DeviceItem.ID> = []

    /// Nil when nothing changed that a person needs to hear.
    mutating func next(_ devices: [DeviceItem]) -> String? {
        let old = last
        last = devices.filter { $0.state != .idle }
        var news: [String] = []
        for device in last {
            let before = old.first { $0.id == device.id }
            let isNew = met.insert(device.id).inserted
            guard before.map({ $0.state != device.state || $0.trouble != device.trouble }) ?? isNew else { continue }
            news.append(Self.words(device))
        }
        for device in old where device.state.holdsASession && !last.contains(where: { $0.id == device.id }) {
            news.append("\(device.name) is no longer near.")
        }
        return news.isEmpty ? nil : news.joined(separator: " ").odSpoken
    }

    /// The name and the state come first: the map shows them, but not to everyone.
    private static func words(_ device: DeviceItem) -> String {
        if device.state == .ready { return "\(device.name) is near. press it to connect." }
        // A missing permission belongs to this mac.
        let who = device.state == .denied ? "this mac" : device.name
        let text = device.says ?? device.state.strip(device.name, trouble: device.trouble)?.text
        return ["\(who), \(device.state.word(device.trouble)).", text].compactMap { $0 }.joined(separator: " ")
    }
}

extension String {
    /// VoiceOver reads the signs of a shortcut badly, or not at all.
    var odSpoken: String { replacingOccurrences(of: "⌃⌥⌘ esc", with: "control option command escape") }
}
