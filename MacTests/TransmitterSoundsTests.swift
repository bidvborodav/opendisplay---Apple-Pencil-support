import XCTest

/// Chapter 4 of the manual: which sound the transmitter plays at which moment.
final class TransmitterSoundsTests: XCTestCase {
    private var sounds = TransmitterSounds()
    private var now: TimeInterval = 100

    override func setUp() { (sounds, now) = (TransmitterSounds(), 100) }

    private func item(_ id: String, _ state: TransmitterState) -> DeviceItem {
        DeviceItem(id: id, name: id, kind: .mac, link: .cable, state: state)
    }

    /// One device goes to a state. Nil takes it off the list.
    private func step(_ state: TransmitterState?, end: SessionEnd? = nil, pressed: Bool = false, open: Bool = false) -> SoundCue? {
        sounds.next(TransmitterChange(devices: state.map { [item("A", $0)] } ?? [], ended: end.map { [("A", $0)] } ?? [],
                                      pressed: pressed ? ["A"] : []), sheetIsOpen: open, now: now)
    }

    private func connect(_ live: TransmitterState = .extending) {
        _ = step(.ready)
        _ = step(.starting, pressed: true)
        _ = step(live)
    }

    func testAPressIsHeardAndThenThePicture() {
        XCTAssertNil(step(.ready))
        XCTAssertEqual(step(.starting, pressed: true), .connect)
        XCTAssertNil(step(.starting))
        XCTAssertEqual(step(.extending), .live)
        XCTAssertNil(step(.extending))
    }

    func testAStartByItselfHasOnlyThePicture() {
        XCTAssertNil(step(.ready))
        XCTAssertNil(step(.starting))
        XCTAssertEqual(step(.mirroring), .live)
    }

    func testAsleepAndBack() {
        connect()
        XCTAssertEqual(step(.asleep, end: .asleep), .asleep)
        XCTAssertNil(step(.starting))
        XCTAssertNil(step(.extending), "only the receiver says that it is back")
    }

    func testDroppedOnceAndBack() {
        connect()
        XCTAssertEqual(step(.lost), .dropped)
        XCTAssertNil(step(.lost))
        XCTAssertNil(step(.extending))
        XCTAssertEqual(step(.lost), .dropped)
    }

    func testLostAfterTrying() {
        connect()
        _ = step(.lost)
        XCTAssertEqual(step(nil, end: .gone), .lost)
    }

    /// Its session waits 12 seconds, and the sheet shows reconnecting.
    func testAnIPhoneAppThatIsQuitSoundsLikeALostConnection() {
        connect()
        XCTAssertEqual(step(.lost), .dropped)
        XCTAssertEqual(step(.ready, end: .gone), .lost)
    }

    func testEndsOfAPicture() {
        for (end, cue) in [(SessionEnd.asked, SoundCue.disconnect), (.closed, .disconnect), (.gone, .lost)] {
            for after in [TransmitterState.ready, nil] {
                sounds = TransmitterSounds()
                connect()
                XCTAssertEqual(step(after, end: end), cue, "\(end)")
            }
        }
        for end in [SessionEnd.replaced, .retried, .restart] {
            sounds = TransmitterSounds()
            connect()
            XCTAssertNil(step(.ready, end: end), "\(end)")
        }
    }

    func testAnEndWithoutAPictureIsSilent() {
        for end in [SessionEnd.asked, .closed, .gone, .restart, .retried, .asleep, .replaced] {
            sounds = TransmitterSounds()
            _ = step(.ready)
            _ = step(.starting)
            XCTAssertNil(step(.ready, end: end), "\(end)")
        }
    }

    func testANewSessionAfterAnEndIsHeardAgain() {
        for end in [SessionEnd.asked, .closed, .gone, .replaced] {
            sounds = TransmitterSounds()
            connect()
            _ = step(.ready, end: end)
            XCTAssertNil(step(.starting))
            XCTAssertEqual(step(.extending), .live, "\(end)")
        }
    }

    func testFailedAndTriedAgain() {
        _ = step(.ready)
        _ = step(.starting, pressed: true)
        XCTAssertEqual(step(.failed), .failed)
        XCTAssertEqual(step(.starting, end: .retried, pressed: true), .connect)
        XCTAssertEqual(step(.extending), .live)
    }

    func testASettingIsSilentUntilThePictureIsBack() {
        connect()
        XCTAssertNil(step(.starting, end: .restart))
        now += SoundTime.restart
        XCTAssertNil(step(.mirroring))
        XCTAssertEqual(step(.ready, end: .asked), .disconnect, "it is a normal session again")
    }

    func testASettingThatGoesWrongOrTakesTooLong() {
        connect()
        _ = step(.starting, end: .restart)
        XCTAssertEqual(step(.failed), .failed)
        sounds = TransmitterSounds()
        connect()
        _ = step(.starting, end: .restart)
        now += SoundTime.restart + 0.1
        XCTAssertEqual(step(.extending), .live)
    }

    func testARetryAfterASettingWentWrongIsHeard() {
        connect()
        _ = step(.starting, end: .restart)
        _ = step(.failed)
        XCTAssertEqual(step(.starting, end: .retried, pressed: true), .connect)
        XCTAssertEqual(step(.extending), .live)
    }

    func testASecondSessionForOneDeviceIsDroppedInSilence() {
        connect()
        XCTAssertNil(step(.extending, end: .replaced))
        XCTAssertEqual(step(.ready, end: .asked), .disconnect)
    }

    func testAPictureThatIsBuiltAgainIsSilent() {
        connect()
        for state in [TransmitterState.starting, .extending, .recovering, .extending, .silent, .extending] {
            XCTAssertNil(step(state), "\(state)")
        }
    }

    func testQuietStates() {
        for state in [TransmitterState.denied, .checkDevice, .recovering, .silent] {
            connect()
            XCTAssertNil(step(state), "\(state)")
        }
    }

    func testThePointerComesHome() {
        connect()
        XCTAssertNil(step(.sharing), "the receiver plays the way there")
        XCTAssertEqual(step(.extending), .crossBack)
        _ = step(.sharing)
        XCTAssertNil(step(.silent))
        _ = step(.sharing)
        XCTAssertEqual(step(.lost), .dropped)
        _ = step(.sharing)
        XCTAssertEqual(step(.ready, end: .asked), .disconnect)
    }

    func testANewDeviceIsHeardOnceWhileTheSheetIsOpen() {
        XCTAssertEqual(step(.ready, open: true), .near)
        XCTAssertNil(step(nil, open: true))
        XCTAssertNil(step(.ready, open: true))
    }

    func testADeviceFromBeforeTheSheetOpenedIsSilent() {
        XCTAssertNil(step(.ready))
        XCTAssertNil(step(.ready, open: true))
        XCTAssertNil(step(nil))
        XCTAssertNil(step(.ready, open: true))
    }

    func testSeveralDevicesGiveOneSoundAndTheErrorFirst() {
        func both(_ a: TransmitterState, _ b: TransmitterState, ended: [(id: String, end: SessionEnd)] = []) -> SoundCue? {
            sounds.next(TransmitterChange(devices: [item("A", a), item("B", b)], ended: ended), sheetIsOpen: false, now: now)
        }
        _ = both(.starting, .starting)
        XCTAssertEqual(both(.extending, .extending), .live)
        XCTAssertEqual(both(.asleep, .lost), .dropped)
        _ = both(.extending, .extending)
        XCTAssertEqual(both(.ready, .ready, ended: [("A", .asked), ("B", .gone)]), .lost)
    }

    func testQuittingEndsAPicture() {
        XCTAssertNil(sounds.quitting)
        _ = step(.ready)
        XCTAssertNil(sounds.quitting)
        connect()
        XCTAssertEqual(sounds.quitting, .disconnect)
        _ = step(.ready, end: .asked)
        XCTAssertNil(sounds.quitting)
    }
}
