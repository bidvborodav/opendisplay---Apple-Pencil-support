import XCTest

final class DeviceNewsTests: XCTestCase {
    private func item(_ name: String, _ state: TransmitterState, trouble: TroubleKind? = nil) -> DeviceItem {
        DeviceItem(id: name, name: name, kind: .mac, link: .cable, state: state, trouble: trouble)
    }

    func testANewDeviceIsSpokenOnceWhateverElseIsWrong() {
        var news = DeviceNews()
        XCTAssertNil(news.next([]))
        XCTAssertEqual(news.next([item("A", .failed)]), "the connection did not start. press A to retry.")
        XCTAssertEqual(news.next([item("A", .failed), item("B", .ready)]), "B is near. press it to connect.")
        XCTAssertNil(news.next([item("A", .failed)]))
        XCTAssertNil(news.next([item("A", .failed), item("B", .ready)]), "it came and went without a picture")
    }

    func testAChangeNamesItsDevice() {
        var news = DeviceNews()
        _ = news.next([item("A", .extending), item("B", .extending)])
        XCTAssertEqual(news.next([item("A", .extending), item("B", .lost)]),
                       "B: the connection dropped. OpenDisplay tries again for 10 seconds.")
        XCTAssertNil(news.next([item("A", .extending), item("B", .lost)]))
        XCTAssertEqual(news.next([item("A", .extending)]), "B is no longer near.")
    }

    func testTroubleIsAChangeAndASizeIsNot() {
        var news = DeviceNews(), device = item("A", .checkDevice)
        _ = news.next([device])
        device.trouble = .locked
        XCTAssertEqual(news.next([device]), "A is locked. unlock it, and OpenDisplay tries again by itself.")
        device.size = .native
        XCTAssertNil(news.next([device]))
    }

    func testTheShortcutIsSpokenInWords() {
        var news = DeviceNews()
        XCTAssertEqual(news.next([item("A", .sharing)]),
                       "your mouse and keyboard are on A. press control option command escape to take them back.")
    }
}
