import Foundation

/// One step of the transmitter: the devices now, and what happened since the last step.
struct TransmitterChange {
    var devices: [DeviceItem]
    var ended: [(id: DeviceItem.ID, end: SessionEnd)] = []
    /// Connect or retry was pressed. A device can also start by itself.
    var pressed: Set<DeviceItem.ID> = []
}

/// Which sound a change of the devices plays.
struct TransmitterSounds {
    private struct Memory {
        var state = TransmitterState.idle
        /// The session had a picture, so the next one continues it.
        var hadPicture = false
        var quietUntil = -TimeInterval.infinity
    }

    private var known: [DeviceItem.ID: Memory] = [:]

    /// While a device shows a picture, quitting ends it.
    var quitting: SoundCue? { known.values.contains(where: \.state.isLive) ? .disconnect : nil }

    mutating func next(_ change: TransmitterChange, sheetIsOpen: Bool, now: TimeInterval) -> SoundCue? {
        var cues = change.ended.compactMap { ended($0.id, $0.end, now: now) }
        for device in change.devices {
            if known[device.id] == nil, device.state == .ready, sheetIsOpen { cues.append(.near) }
            if let cue = moved(device.id, to: device.state, isPressed: change.pressed.contains(device.id), now: now) { cues.append(cue) }
        }
        for id in known.keys where !change.devices.contains(where: { $0.id == id }) { known[id]?.state = .idle }
        return cues.loudest
    }

    private mutating func ended(_ id: DeviceItem.ID, _ end: SessionEnd, now: TimeInterval) -> SoundCue? {
        guard known[id]?.hadPicture == true else { return nil }
        // It sleeps, and returns as the same session.
        if end == .asleep { return nil }
        known[id]?.hadPicture = false
        switch end {
        case .asked, .closed: return .disconnect
        case .gone: return .lost
        case .restart: known[id]?.quietUntil = now + SoundTime.restart
        case .retried, .asleep, .replaced: break
        }
        return nil
    }

    private mutating func moved(_ id: DeviceItem.ID, to state: TransmitterState, isPressed: Bool,
                                now: TimeInterval) -> SoundCue? {
        var device = known[id] ?? Memory()
        defer { known[id] = device }
        let was = device.state
        device.state = state
        if isPressed { device.quietUntil = -.infinity }
        if state == .starting, isPressed { return .connect }
        guard was != state else {
            // Of two sessions for one device, one was dropped and the other has the picture.
            if state.isLive { device.hadPicture = true }
            return nil
        }
        switch state {
        case .asleep: return device.hadPicture ? .asleep : nil
        case .lost: return .dropped
        case .failed: return .failed
        case .extending, .mirroring, .sharing, .silent:
            let continues = device.hadPicture || now <= device.quietUntil
            (device.hadPicture, device.quietUntil) = (true, -.infinity)
            if !continues { return .live }
            return was == .sharing && state != .silent ? .crossBack : nil
        case .idle, .ready, .starting, .denied, .recovering, .checkDevice: return nil
        }
    }
}
