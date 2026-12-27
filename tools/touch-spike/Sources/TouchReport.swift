import Foundation

/// The HID report of a ten-finger touch screen. The layout and the rule for
/// empty slots follow Vibepollo's `touchscreen_policy.cpp` (GPL-3.0),
/// https://github.com/Nonary/Vibepollo/pull/775.
enum TouchReport {
    struct Contact {
        var id: Int
        /// False in the one report that lifts the finger.
        var down = true
        /// 0...1 from the top left of the display.
        var x: Double
        var y: Double
    }

    static let maxContacts = 10
    static let logicalMax = 32767
    static let inputID: UInt8 = 1
    static let featureID: UInt8 = 2
    static let size = 1 + maxContacts * 6 + 1

    static let descriptor: [UInt8] = {
        var d: [UInt8] = [0x05, 0x0D, 0x09, 0x04, 0xA1, 0x01, 0x85, inputID] // Digitizer, Touch Screen
        for _ in 0..<maxContacts {
            d += [0x05, 0x0D, 0x09, 0x22, 0xA1, 0x02]                    // Finger
            d += [0x09, 0x42, 0x09, 0x32, 0x09, 0x47]                    // Tip, In Range, Confidence
            d += [0x15, 0x00, 0x25, 0x01, 0x75, 0x01, 0x95, 0x03, 0x81, 0x02]
            d += [0x95, 0x05, 0x81, 0x03]                                // padding
            d += [0x09, 0x51, 0x25, UInt8(maxContacts - 1), 0x75, 0x08, 0x95, 0x01, 0x81, 0x02] // id
            d += [0x05, 0x01, 0x26, 0xFF, 0x7F, 0x75, 0x10, 0x95, 0x01]
            d += [0x09, 0x30, 0x81, 0x02, 0x09, 0x31, 0x81, 0x02, 0xC0]  // X, Y
        }
        d += [0x05, 0x0D, 0x09, 0x54, 0x25, UInt8(maxContacts), 0x75, 0x08, 0x95, 0x01, 0x81, 0x02] // count
        d += [0x85, featureID, 0x09, 0x55, 0xB1, 0x02, 0xC0]             // Contact Count Maximum
        return d
    }()

    static func pack(_ contacts: [Contact]) -> [UInt8] {
        var report = [UInt8](repeating: 0, count: size)
        report[0] = inputID
        // An empty slot keeps its id: all zeros would read as "finger 0, lifted".
        for slot in 0..<maxContacts { report[1 + slot * 6 + 1] = UInt8(slot) }
        for contact in contacts {
            precondition((0..<maxContacts).contains(contact.id))
            let at = 1 + contact.id * 6
            report[at] = contact.down ? 0b111 : 0b100
            for (offset, value) in [(2, contact.x), (4, contact.y)] {
                let logical = Int((min(max(value, 0), 1) * Double(logicalMax)).rounded())
                report[at + offset] = UInt8(logical & 0xFF)
                report[at + offset + 1] = UInt8(logical >> 8)
            }
        }
        report[size - 1] = UInt8(contacts.count)
        return report
    }

    /// WindowServer crashes on a `displayUUID` that is not a well-formed string.
    static func checkedUUID(_ text: String) -> String? { UUID(uuidString: text)?.uuidString }

    static func selftest() -> Bool {
        var ok = true
        func expect(_ condition: Bool, _ what: String) {
            print(condition ? "ok   \(what)" : "FAIL \(what)")
            ok = ok && condition
        }
        let empty = pack([])
        expect(empty.count == 62, "a report has 62 bytes")
        expect((0..<maxContacts).allSatisfy { empty[1 + $0 * 6] == 0 && empty[2 + $0 * 6] == UInt8($0) },
               "empty slots are up and keep their ids")
        expect(empty.last == 0, "an empty report counts no finger")
        // Bits declared by the descriptor: 10 fingers of 8 + 8 + 16 + 16, the count, the id.
        expect(descriptor.filter { $0 == 0xA1 }.count == 11 && descriptor.filter { $0 == 0xC0 }.count == 11,
               "every collection is closed")
        let two = pack([.init(id: 0, x: 0, y: 1), .init(id: 3, x: 2, y: -1)])
        expect(Array(two[1...6]) == [7, 0, 0, 0, 0xFF, 0x7F], "0 and 1 reach the ends of the range")
        expect(Array(two[19...24]) == [7, 3, 0xFF, 0x7F, 0, 0], "values outside are clamped")
        expect(two.last == 2, "two fingers are counted")
        let down = pack([.init(id: 1, x: 0.5, y: 0.25)])
        let up = pack([.init(id: 1, down: false, x: 0.5, y: 0.25)])
        expect(up[7] == 0b100 && Array(up[9...12]) == Array(down[9...12]) && up.last == 1,
               "a lift keeps its position")
        expect(checkedUUID("37D8832A-2D66-02CA-B9F7-8F30A301B230") != nil, "a UUID is accepted")
        expect(["", "37D8832A", "37D8832A-2D66-02CA-B9F7-8F30A301B23Z"].allSatisfy { checkedUUID($0) == nil },
               "a malformed UUID is refused")
        return ok
    }
}
