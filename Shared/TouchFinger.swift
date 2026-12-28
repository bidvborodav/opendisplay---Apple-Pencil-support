import Foundation

/// One finger on the glass (PROTOCOL.md 6.9). Also compiled into the touch helper.
struct TouchFinger: Equatable {
    /// Any number, the same until the finger lifts.
    var id: Int
    /// 0...1 from the top left of the display.
    var x: Double
    var y: Double

    /// The fingers of a `touches` message, or nil if any of them is malformed.
    static func list(from message: [String: Any]) -> [TouchFinger]? {
        guard let contacts = message["contacts"] as? [[String: Any]] else { return nil }
        let fingers = contacts.compactMap { contact -> TouchFinger? in
            guard let id = contact["id"] as? Int, let x = contact["x"] as? Double, let y = contact["y"] as? Double,
                  x.isFinite, y.isFinite else { return nil }
            return .init(id: id, x: x, y: y)
        }
        return fingers.count == contacts.count && Set(fingers.map(\.id)).count == fingers.count ? fingers : nil
    }

    var contact: [String: Any] { ["id": id, "x": x, "y": y] }

    /// The helper's input: every finger that is down, as `id,x,y` with spaces between.
    static func line(_ fingers: [TouchFinger]) -> String {
        fingers.map { String(format: "%d,%.5f,%.5f", $0.id, $0.x, $0.y) }.joined(separator: " ")
    }

    /// Reads such a line. Nil if anything is wrong with it.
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
