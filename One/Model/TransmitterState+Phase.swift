extension TransmitterState {
    /// Nil is a device in sight without a session. While the input is away, nothing is more
    /// important than how to take it back.
    init(_ phase: SessionPhase?, inputAway: Bool = false) {
        if inputAway { self = .sharing; return }
        self = switch phase {
        case nil: .ready
        case .needsScreenRecording: .denied
        case .starting: .starting
        case .checkDevice: .checkDevice
        case .live(.extend): .extending
        case .live(.mirror): .mirroring
        case .asleep: .asleep
        case .reconnecting: .lost
        case .silent: .silent
        case .recovering: .recovering
        case .failed: .failed
        }
    }
}

extension TroubleKind {
    init?(_ phase: SessionPhase?) {
        switch phase {
        case .checkDevice(locked: true): self = .locked
        case .failed(appNotOpened: true): self = .appNotOpened
        default: return nil
        }
    }
}
