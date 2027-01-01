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

    func testBothMacsCallItControlled() {
        XCTAssertEqual(TransmitterState.sharing.word, "controlled")
        XCTAssertEqual(ReceiverState.shared.word, "controlled")
    }

    func testOnlyThePersonsTurnHasASentence() {
        XCTAssertEqual(TransmitterState.allCases.filter { $0.strip("A") != nil }, [.failed, .sharing, .silent, .denied, .checkDevice])
        XCTAssertEqual(ReceiverState.allCases.filter { $0.strip("A") != nil }, [.waiting, .update])
        XCTAssertNotEqual(ReceiverState.update.strip("A"), ReceiverState.update.strip("A", otherIsOld: true))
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

    func testConnectedCountSkipsFailedAndStarting() {
        XCTAssertEqual([DeviceItem].fixtures.filter(\.state.isLive).count, 1)
    }
}
