import XCTest

final class SessionPhaseTests: XCTestCase {
    func testAConnection() {
        expect([.starting, .starting, .live(.extend)], after: [.linkUp, .heard, .captureStarted])
        expect([.live(.mirror)], mode: .mirror, after: [.linkUp, .captureStarted], last: 1)
    }

    func testAMissingPermissionOutranksTheLink() {
        expect([.needsScreenRecording, .needsScreenRecording, .needsScreenRecording, .starting],
               after: [.screenRecording(allowed: false), .dialFailed(.openApp), .linkUp, .screenRecording(allowed: true)])
    }

    func testAReconnectReturnsToThePicture() {
        expect([.reconnecting, .reconnecting, .live(.extend)], after: live + [.linkLost, .dialFailed(.none), .linkUp], last: 3)
    }

    /// The watchdog redials at once, and a suspended app accepts every dial.
    func testSilenceLastsUntilTheDeviceAnswers() {
        expect([.silent, .silent, .silent, .silent, .live(.extend)],
               after: live + [.wentSilent, .linkLost, .linkUp, .wentSilent, .heard], last: 5)
    }

    func testSilenceTurnsIntoALostLinkWhenDialsFail() {
        expect([.reconnecting], after: live + [.wentSilent, .linkLost, .dialFailed(.none)], last: 1)
    }

    func testSilenceBeforeTheFirstPictureKeepsNoDisplay() {
        expect([.starting], after: [.linkUp, .wentSilent], last: 1)
    }

    func testCheckDeviceOnlyBeforeTheFirstConnection() {
        expect([.checkDevice(locked: false), .checkDevice(locked: true), .starting],
               after: [.dialFailed(.openApp), .dialFailed(.unlock), .dialFailed(.none)])
        expect([.reconnecting, .reconnecting], after: live + [.dialFailed(.openApp), .dialFailed(.unlock)], last: 2)
    }

    func testAsleepUntilItConnects() {
        XCTAssertEqual(SessionFacts(mode: .extend, awaitingWake: true).phase, .asleep)
        expect([.asleep, .asleep, .starting, .live(.extend)], asleep: true,
               after: [.dialFailed(.unlock), .dialFailed(.none), .linkUp, .captureStarted])
    }

    func testAStoppedCaptureRecovers() {
        expect([.recovering, .recovering, .recovering, .live(.extend)],
               after: live + [.captureStopped(retries: true), .building, .reconfigureFailed, .captureStarted], last: 4)
    }

    func testAStoppedCaptureThatIsNotRetriedFails() {
        expect([.failed(appNotOpened: false)], mode: .mirror, after: live + [.captureStopped(retries: false)], last: 1)
        expect([.recovering, .failed(appNotOpened: false)], after: live + [.captureStopped(retries: true), .gaveUp], last: 2)
    }

    func testAFailedRebuildFailsAndTheNextOneHeals() {
        expect([.starting, .failed(appNotOpened: false), .live(.extend)],
               after: live + [.building, .reconfigureFailed, .captureStarted], last: 3)
    }

    /// A new link does not repair an encoder.
    func testARefusedEncoderOutlivesAReconnect() {
        expect([.failed(appNotOpened: false)], after: live + [.gaveUp, .linkLost, .linkUp, .heard], last: 1)
    }

    func testARefusedEncoderThatWorksAgainShowsThePicture() {
        expect([.live(.extend)], after: live + [.gaveUp, .framesFlow], last: 1)
    }

    func testAnAppThatDidNotOpen() {
        expect([.failed(appNotOpened: true)], after: [.appNotOpened, .dialFailed(.openApp)], last: 1)
    }

    func testEveryPhaseHasAState() {
        let states: [(SessionPhase?, TransmitterState, TroubleKind?)] = [
            (nil, .ready, nil), (.needsScreenRecording, .denied, nil), (.starting, .starting, nil),
            (.checkDevice(locked: false), .checkDevice, nil), (.checkDevice(locked: true), .checkDevice, .locked),
            (.live(.extend), .extending, nil), (.live(.mirror), .mirroring, nil), (.asleep, .asleep, nil),
            (.reconnecting, .lost, nil), (.silent, .silent, nil), (.recovering, .recovering, nil),
            (.failed(appNotOpened: false), .failed, nil), (.failed(appNotOpened: true), .failed, .appNotOpened),
        ]
        for (phase, state, trouble) in states {
            XCTAssertEqual(TransmitterState(phase), state)
            XCTAssertEqual(TroubleKind(phase), trouble)
        }
    }

    func testInputThatIsAwayOutranksThePhase() {
        for phase in [SessionPhase.live(.extend), .recovering, .failed(appNotOpened: false)] {
            XCTAssertEqual(TransmitterState(phase, inputAway: true), .sharing)
        }
    }

    private let live: [SessionFacts.Event] = [.linkUp, .heard, .captureStarted]

    /// The phase after each event, or after each of the `last` ones.
    private func expect(_ phases: [SessionPhase], mode: CaptureMode = .extend, asleep: Bool = false,
                        after events: [SessionFacts.Event], last: Int? = nil, line: UInt = #line) {
        var facts = SessionFacts(mode: mode, awaitingWake: asleep)
        let seen = events.map { event in facts.apply(event); return facts.phase }
        XCTAssertEqual(Array(seen.suffix(last ?? seen.count)), phases, line: line)
    }
}
