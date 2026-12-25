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
            let text = ConnectHelp([device]).text
            // A sentence for the eye leaves out what the map shows.
            news.append(text.flatMap { $0.contains(device.name) ? $0 : nil }
                ?? ["\(device.name), \(device.state.word).", text].compactMap { $0 }.joined(separator: " "))
        }
        for device in old where device.state.holdsASession && !last.contains(where: { $0.id == device.id }) {
            news.append("\(device.name) is no longer near.")
        }
        return news.isEmpty ? nil : news.joined(separator: " ").odSpoken
    }
}

extension String {
    /// VoiceOver reads the signs of a shortcut badly, or not at all.
    var odSpoken: String { replacingOccurrences(of: "⌃⌥⌘esc", with: "control option command escape") }
}
