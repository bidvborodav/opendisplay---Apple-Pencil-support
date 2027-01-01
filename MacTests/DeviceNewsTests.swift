import XCTest

final class DeviceNewsTests: XCTestCase {
    private func item(_ name: String, _ state: TransmitterState, trouble: TroubleKind? = nil) -> DeviceItem {
        DeviceItem(id: name, name: name, kind: .mac, link: .cable, state: state, trouble: trouble)
    }

    func testANewDeviceIsSpokenOnceWhateverElseIsWrong() {
        var news = DeviceNews()
        XCTAssertNil(news.next([]))
        XCTAssertEqual(news.next([item("A", .failed)]), "A, failed. the connection did not start. check the cable, then try again.")
        XCTAssertEqual(news.next([item("A", .failed), item("B", .ready)]), "B is near. press it to connect.")
        XCTAssertNil(news.next([item("A", .failed)]))
        XCTAssertNil(news.next([item("A", .failed), item("B", .ready)]), "it came and went without a picture")
    }

    func testAChangeNamesItsDevice() {
        var news = DeviceNews()
        _ = news.next([item("A", .extending), item("B", .extending)])
        XCTAssertEqual(news.next([item("A", .extending), item("B", .lost)]),
                       "B, reconnecting. the connection dropped. OpenDisplay tries again for 10 seconds.")
        XCTAssertNil(news.next([item("A", .extending), item("B", .lost)]))
        XCTAssertEqual(news.next([item("A", .extending)]), "B is no longer near.")
    }

    func testEveryStateNamesItsDevice() {
        for state in TransmitterState.allCases where state != .idle {
            var news = DeviceNews()
            XCTAssertTrue(news.next([item("Spare Mac", state)])?.contains("Spare Mac") == true, "\(state)")
        }
        var news = DeviceNews()
        XCTAssertEqual(news.next([item("A", .extending)]), "A, extending.")
        XCTAssertEqual(news.next([item("A", .mirroring)]), "A, mirroring. it copies this mac. display size works in extend mode.")
    }

    func testTheReceiverSpeaksItsStateToo() {
        XCTAssertEqual(ReceiverState.receiving.spoken("Spare Mac"), "receiving.")
        XCTAssertEqual(ReceiverState.hidden.spoken("Spare Mac"), "window closed. the picture still arrives. press this mac to see it.")
        XCTAssertNotEqual(ReceiverState.update.spoken("Spare Mac"), ReceiverState.update.spoken("Spare Mac", otherIsOld: true))
    }

    func testTroubleIsAChangeAndASizeIsNot() {
        var news = DeviceNews(), device = item("A", .checkDevice)
        _ = news.next([device])
        device.trouble = .locked
        XCTAssertEqual(news.next([device]), "A, check device. unlock A. the picture starts by itself.")
        device.size = .native
        XCTAssertNil(news.next([device]))
    }

    func testTheShortcutIsSpokenInWords() {
        var news = DeviceNews()
        XCTAssertEqual(news.next([item("A", .sharing)]),
                       "A, controlled. press control option command escape to take your mouse and keyboard back.")
    }
}
