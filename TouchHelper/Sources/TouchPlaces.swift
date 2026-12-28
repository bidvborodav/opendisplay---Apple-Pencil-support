import Foundation

/// A finger as the app sends it.
struct TouchFinger: Equatable {
    /// Any number, the same until the finger lifts.
    var id: Int
    /// 0...1 from the top left of the display.
    var x: Double
    var y: Double

    /// One line of input: every finger that is down, as `id,x,y` with spaces between. Nil if anything is wrong with it.
    static func parse(_ line: String) -> [TouchFinger]? {
        var fingers: [TouchFinger] = []
        for part in line.split(separator: " ") {
            let fields = part.split(separator: ",", omittingEmptySubsequences: false)
            guard fields.count == 3, let id = Int(fields[0]), let x = Double(fields[1]), let y = Double(fields[2]),
                  x.isFinite, y.isFinite, !fingers.contains(where: { $0.id == id }) else { return nil }
            fingers.append(.init(id: id, x: x, y: y))
        }
        return fingers
    }
}

/// Gives each finger one of the places in the report, and lifts those that are missing.
struct TouchPlaces {
    /// The finger in each place.
    private var fingers = [TouchFinger?](repeating: nil, count: TouchReport.maxContacts)

    /// What to report for the fingers that are down now. A finger without a free place is left out.
    mutating func update(_ now: [TouchFinger]) -> [TouchReport.Contact] {
        let before = fingers
        var contacts: [TouchReport.Contact] = []
        for finger in now {
            // A place that is freed by this report still has its lift to send.
            guard let place = before.firstIndex(where: { $0?.id == finger.id })
                ?? fingers.indices.first(where: { fingers[$0] == nil }) else { continue }
            fingers[place] = finger
            contacts.append(.init(id: place, x: finger.x, y: finger.y))
        }
        for (place, old) in before.enumerated() {
            guard let old, !now.contains(where: { $0.id == old.id }) else { continue }
            fingers[place] = nil
            contacts.append(.init(id: place, down: false, x: old.x, y: old.y))
        }
        return contacts
    }
}
