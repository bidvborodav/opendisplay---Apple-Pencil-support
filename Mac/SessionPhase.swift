/// What one session is doing, for a screen to show. The status texts say the same in words.
enum SessionPhase: Equatable {
    case needsScreenRecording
    /// The device is being dialed, or its display is being built.
    case starting
    /// On the cable, but it needs a hand there. Only before the first connection.
    case checkDevice(locked: Bool)
    case live(CaptureMode)
    case asleep
    /// Was connected, and is dialed again until the grace period ends.
    case reconnecting
    /// Connected before and quiet now. The display stays.
    case silent
    /// The picture stopped, and the sender starts it again.
    case recovering
    /// Needs a press. Android opens the receiver app on a dial: `appNotOpened` is when it did not.
    case failed(appNotOpened: Bool)
}

/// The facts behind a phase. Permission, link and capture change apart from
/// each other, so no single event can say which phase comes next.
struct SessionFacts {
    enum Event {
        case screenRecording(allowed: Bool)
        case building, captureStarted
        case captureStopped(retries: Bool)
        case reconfigureFailed
        /// Nothing left to try: the encoder or the capture is refused for good.
        case gaveUp
        /// The encoder proved itself again with a run of frames.
        case framesFlow
        case linkUp, linkLost
        /// Nothing arrives, though a dial may still be accepted.
        case wentSilent
        /// The device itself answered.
        case heard
        case dialFailed(Hint)
        case appNotOpened
    }

    enum Hint { case none, openApp, unlock }

    private enum Link { case dialing(Hint), asleep, up, lost, silent }
    private enum Capture { case none, live, stopped }

    private let mode: CaptureMode
    private var link: Link
    private var capture = Capture.none
    private var everConnected = false
    private var screenRecordingMissing = false
    private var failure: SessionPhase?

    init(mode: CaptureMode, awaitingWake: Bool) {
        self.mode = mode
        link = awaitingWake ? .asleep : .dialing(.none)
    }

    mutating func apply(_ event: Event) {
        switch event {
        case .screenRecording(let allowed): screenRecordingMissing = !allowed
        // A recovery builds too, and stays a recovery.
        case .building: if capture == .live { capture = .none }
        case .captureStarted: (capture, failure) = (.live, nil)
        case .framesFlow: failure = nil
        case .captureStopped(let retries):
            capture = .stopped
            if !retries { failure = .failed(appNotOpened: false) }
        // While the capture recovers, the next round tries again.
        case .reconfigureFailed: if capture != .stopped { failure = .failed(appNotOpened: false) }
        case .gaveUp: failure = .failed(appNotOpened: false)
        case .appNotOpened: failure = .failed(appNotOpened: true)
        case .linkUp:
            everConnected = true
            // A suspended app still accepts a dial, so this ends no silence.
            if case .silent = link { break }
            link = .up
        case .heard: link = .up
        case .wentSilent: link = .silent
        case .linkLost: if case .silent = link { break } else { link = .lost }
        case .dialFailed(let hint):
            if case .asleep = link { break }
            link = everConnected ? .lost : .dialing(hint)
        }
    }

    var phase: SessionPhase {
        if let failure { return failure }
        if screenRecordingMissing { return .needsScreenRecording }
        switch link {
        case .dialing(.none): return .starting
        case .dialing(let hint): return .checkDevice(locked: hint == .unlock)
        case .asleep: return .asleep
        case .lost: return .reconnecting
        case .silent where capture == .live: return .silent
        case .silent, .up:
            return switch capture {
            case .none: .starting
            case .live: .live(mode)
            case .stopped: .recovering
            }
        }
    }
}
