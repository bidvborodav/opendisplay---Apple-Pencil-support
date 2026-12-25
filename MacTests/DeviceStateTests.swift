import XCTest

final class DeviceStateTests: XCTestCase {
    func testCodesFollowTheManual() {
        XCTAssertEqual(TransmitterState.allCases.map(\.code), (0...12).map { "t\($0)" })
        XCTAssertEqual(ReceiverState.allCases.map(\.code), (0...5).map { "r\($0)" })
    }

    func testLiveStates() {
        XCTAssertEqual(TransmitterState.allCases.filter(\.isLive),
                       [.extending, .mirroring, .sharing, .silent])
    }

    func testSentenceNamesTheDevice() {
        XCTAssertEqual(TransmitterState.sharing.say("Spare Mac"),
            "your mouse and keyboard are on Spare Mac. press ⌃⌥⌘esc to take them back.")
    }

    func testBothMacsCallItControlled() {
        XCTAssertEqual(TransmitterState.sharing.word, "controlled")
        XCTAssertEqual(ReceiverState.shared.word, "controlled")
    }

    func testTheDrawingSaysWhatNeedsNoSentence() {
        XCTAssertEqual(TransmitterState.allCases.filter { $0.say("Spare Mac") == nil }, [.mirroring])
        XCTAssertEqual(ReceiverState.allCases.filter { $0.say("Studio Mac") == nil }, [.receiving])
    }

    func testCheckDeviceHasItsOwnMark() {
        XCTAssertEqual(TransmitterState.allCases.filter { $0.mark == .check }, [.checkDevice])
    }

    func testAMissingPermissionBelongsToThisMac() {
        XCTAssertEqual(TransmitterState.allCases.filter { $0.mark == .lock }, [.denied])
        XCTAssertEqual(TransmitterState.denied.word(.reopen), "reopen needed")
        XCTAssertEqual(TransmitterState.denied.word(nil), "needs permission")
        XCTAssertEqual(TransmitterState.denied.onDevice, .ready, "nothing is wrong with the device")
        XCTAssertEqual(TransmitterState.failed.onDevice, .failed)
    }

    func testTroubleSaysWhatToDo() {
        XCTAssertEqual(TransmitterState.checkDevice.say("Tablet", trouble: .locked),
            "Tablet is locked. unlock it, and OpenDisplay tries again by itself.")
        XCTAssertEqual(TransmitterState.failed.say("Tablet", trouble: .appNotOpened),
            "OpenDisplay did not open on Tablet. install it there, or allow the usb accessory. then press Tablet to retry.")
    }

    func testConnectedCountSkipsFailedAndStarting() {
        XCTAssertEqual([DeviceItem].fixtures.filter(\.state.isLive).count, 1)
    }
}
