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

    func testConnectedCountSkipsFailedAndStarting() {
        XCTAssertEqual([DeviceItem].fixtures.filter(\.state.isLive).count, 1)
    }
}
