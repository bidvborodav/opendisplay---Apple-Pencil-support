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
