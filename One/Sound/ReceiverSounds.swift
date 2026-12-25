import Foundation

/// Which sound a change of the receiver plays. Unknown reasons are silent.
struct ReceiverSounds {
    private var last = ReceiverFacts()
    private var quietUntil = -TimeInterval.infinity

    mutating func next(_ facts: ReceiverFacts, now: TimeInterval) -> SoundCue? {
        let old = last
        last = facts
        var cues: [SoundCue] = []
        if facts.outdated != nil, old.outdated == nil { cues.append(.failed) }
        if facts.inputHere, !old.inputHere { cues.append(.cross) }
        switch (old.hasPicture, facts.hasPicture) {
        case (false, true):
            if now > quietUntil { cues.append(.live) }
            quietUntil = -.infinity
        case (true, false):
            switch facts.ending {
            case .ended: cues.append(.disconnect)
            case .restart: quietUntil = now + SoundTime.restart
            case nil: break
            }
        default: break
        }
        return cues.loudest
    }
}
