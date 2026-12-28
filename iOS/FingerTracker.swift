import Foundation

/// Decides for each gesture whether its fingers go out as `touches` or the old way, and names them.
/// A gesture lasts from the first finger that lands until the last one lifts, and never mixes both ways.
struct FingerTracker {
    typealias Finger = (key: ObjectIdentifier, x: Double, y: Double)

    /// This gesture goes out as `touches`, so the old gesture code must not see its fingers.
    var isNative: Bool { offer != nil }

    /// The sender's offer that this gesture started under.
    private var offer: Int?
    private var onGlass: Set<ObjectIdentifier> = []
    /// Lifted for the sender while still on the glass. They do nothing until they really lift.
    private var ignored: Set<ObjectIdentifier> = []
    private var ids: [ObjectIdentifier: Int] = [:]
    private var nextID = 1
    private var sent: [TouchFinger] = []

    /// `down`: every finger on the glass now. `offer`: a number that is new each time the sender turns
    /// native touch on, nil while it is off. Returns the fingers to send, or nil when there is nothing to send.
    mutating func update(_ down: [Finger], penDown: Bool, offer now: Int?) -> [TouchFinger]? {
        let keys = Set(down.map(\.key))
        if onGlass.isEmpty, !keys.isEmpty { offer = now }
        onGlass = keys
        guard isNative else { return nil }
        ignored = penDown || offer != now ? keys : ignored.intersection(keys)
        ids = ids.filter { keys.contains($0.key) }
        let fingers = down.filter { !ignored.contains($0.key) }.map { finger -> TouchFinger in
            let id = ids[finger.key] ?? nextID
            if id == nextID { nextID += 1 }
            ids[finger.key] = id
            return .init(id: id, x: finger.x, y: finger.y)
        }
        guard fingers != sent else { return nil }
        sent = fingers
        return fingers
    }

    /// The app leaves the foreground. True when the sender has to be told.
    mutating func liftAll() -> Bool {
        ignored = onGlass
        defer { sent = [] }
        return !sent.isEmpty
    }
}
