import XCTest

/// Chapter 4 of the manual: which sound the receiver plays at which moment.
final class ReceiverSoundsTests: XCTestCase {
    private var sounds = ReceiverSounds()
    private var facts = ReceiverFacts()
    private var now: TimeInterval = 100

    override func setUp() { (sounds, facts, now) = (ReceiverSounds(), ReceiverFacts(), 100) }

    private func step(_ change: (inout ReceiverFacts) -> Void) -> SoundCue? {
        change(&facts)
        return sounds.next(facts, now: now)
    }

    private func picture(_ on: Bool) -> SoundCue? { step { ($0.connected, $0.streaming, $0.hasPicture) = (on, on, on) } }

    func testThePictureArrivesOnce() {
        XCTAssertNil(step { $0.connected = true })
        XCTAssertEqual(picture(true), .live)
        XCTAssertNil(step { $0.pictureWidth = 100 })
        XCTAssertNil(step { $0.windowHidden = true })
        XCTAssertNil(step { $0.windowHidden = false })
    }

    /// The shape of the last picture is still known, so `streaming` is early.
    func testAConnectionWithoutAPictureIsSilent() {
        XCTAssertNil(step { ($0.connected, $0.streaming) = (true, true) })
        XCTAssertEqual(step { $0.hasPicture = true }, .live)
    }

    func testTheOtherMacEndsTheSession() {
        _ = picture(true)
        XCTAssertNil(step { $0.ending = .ended })
        XCTAssertEqual(picture(false), .disconnect)
        XCTAssertNil(step { $0.ending = nil })
        XCTAssertEqual(picture(true), .live)
    }

    func testAnEndBeforeTheFirstPictureIsSilent() {
        _ = step { $0.connected = true }
        XCTAssertNil(step { $0.ending = .ended })
        XCTAssertNil(step { $0.connected = false })
    }

    func testAnUnknownReasonIsSilentAndThePictureReturns() {
        _ = picture(true)
        XCTAssertNil(picture(false))
        XCTAssertEqual(picture(true), .live)
    }

    func testARestartIsSilentForTenSeconds() {
        for (wait, cue) in [(SoundTime.restart, nil), (SoundTime.restart + 0.1, SoundCue.live)] {
            setUp()
            _ = picture(true)
            _ = step { $0.ending = .restart }
            XCTAssertNil(picture(false))
            now += wait
            _ = step { ($0.connected, $0.ending) = (true, nil) }
            XCTAssertEqual(picture(true), cue, "\(wait)")
        }
    }

    func testTheRestartIsForgottenAfterThePicture() {
        _ = picture(true)
        _ = step { $0.ending = .restart }
        _ = picture(false)
        _ = step { $0.ending = nil }
        XCTAssertNil(picture(true))
        XCTAssertNil(picture(false))
        XCTAssertEqual(picture(true), .live)
    }

    func testThePointerArrives() {
        _ = picture(true)
        XCTAssertEqual(step { $0.inputHere = true }, .cross)
        XCTAssertNil(step { $0.inputHere = false }, "the other mac plays the way back")
    }

    func testTheVersionsDoNotMatch() {
        XCTAssertEqual(step { $0.outdated = .thisMac }, .failed)
        XCTAssertNil(step { $0.outdated = .thisMac })
        XCTAssertNil(step { $0.outdated = nil })
    }

    func testAFailedListenerIsSilent() {
        XCTAssertNil(step { $0.listenerFailed = true })
    }
}
