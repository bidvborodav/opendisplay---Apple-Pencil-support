import XCTest

final class ConnectRulesTests: XCTestCase {
    private func item(_ name: String, _ state: TransmitterState = .ready, side: DisplayArrangement.Side? = nil,
                      kind: DeviceKind = .mac, link: DeviceLink = .cable, trouble: TroubleKind? = nil) -> DeviceItem {
        DeviceItem(id: name, name: name, kind: kind, link: link, state: state, trouble: trouble, side: side)
    }

    // MARK: places

    func testNewDevicesFillFromTheRightAndNeverBelow() {
        let places = MapPlace.places(for: ["a", "b", "c", "d", "e"].map { item($0) })
        XCTAssertEqual(places, ["a": .right, "b": .left, "c": .above, "d": .upperLeft, "e": .upperRight])
    }

    func testSavedSideGoesFirst() {
        XCTAssertEqual(MapPlace.places(for: [item("new"), item("saved", side: .right)]), ["saved": .right, "new": .left])
    }

    func testSharedSideTakesTheNearestCorner() {
        XCTAssertEqual(MapPlace.places(for: [item("a", side: .left), item("b", side: .left), item("c", side: .left)]),
                       ["a": .left, "b": .upperLeft, "c": .right])
    }

    func testBelowHasOnePlace() {
        XCTAssertEqual(MapPlace.places(for: [item("a", side: .below), item("b", side: .below)]), ["a": .below, "b": .right])
    }

    // MARK: which five

    private func names(_ devices: [DeviceItem]) -> String { ConnectMap.order(devices).map(\.name).joined() }

    func testUpToFiveKeepTheirOrder() {
        XCTAssertEqual(names([item("a"), item("b"), item("c"), item("d"), item("e", .extending)]), "abcde")
    }

    func testAConnectedDeviceIsNeverBehindMore() {
        let six = ["a", "b", "c", "d", "e"].map { item($0) } + [item("f", .extending), item("g")]
        XCTAssertEqual(names(six), "abcdfeg", "the others keep their order")
        for state in TransmitterState.allCases where state != .ready && state != .idle {
            let devices = ConnectMap.order(["a", "b", "c", "d", "e"].map { item($0) } + [item("f", state)])
            XCTAssertTrue(devices.prefix(ConnectMap.fit).contains { $0.name == "f" }, "\(state)")
            XCTAssertTrue(devices.prefix(ConnectMap.fit).contains { $0 == ConnectHelp(devices).device }, "the line speaks of a device in sight")
        }
    }

    // MARK: help line

    private func text(_ devices: DeviceItem..., dismissed: String? = nil) -> String? {
        ConnectHelp(devices, dismissed: dismissed).text
    }

    func testHelpNamesWhatToPress() {
        XCTAssertEqual(ConnectHelp([]).text, "looking for receivers. open OpenDisplay on another mac and choose receiver.")
        XCTAssertEqual(text(item("A")), "A is near. press it to connect.")
        XCTAssertEqual(text(item("A", .failed)), "the connection did not start. press A to retry.")
        XCTAssertEqual(text(item("A", .denied)), "screen recording is off. press A to turn it on.")
        XCTAssertEqual(text(item("A", .denied, trouble: .reopen)), "allowed. A connects after this.")
        XCTAssertEqual(text(item("A", .denied, trouble: .notRecognised)),
                       "macOS does not recognise this copy of OpenDisplay. press A to open page 3.")
        XCTAssertEqual(text(item("A", .extending)), "drag a window across.")
        XCTAssertEqual(text(item("A", .extending), item("B", .extending)), "drag a window to any of them.")
        XCTAssertNil(text(item("A", .mirroring)), "the drawing shows it")
        XCTAssertNil(text(item("A", .mirroring), item("B", .mirroring)))
        XCTAssertEqual(text(item("A", .asleep)), "the display returns when it wakes.")
    }

    func testTroubleKeepsItsOwnSentence() {
        XCTAssertTrue(text(item("Tablet", .failed, trouble: .appNotOpened))?.hasPrefix("OpenDisplay did not open on Tablet.") == true)
        XCTAssertTrue(text(item("Tablet", .checkDevice, trouble: .locked))?.hasPrefix("Tablet is locked.") == true)
    }

    func testAndroidOnUsbHasLongerToComeBack() {
        XCTAssertTrue(text(item("A", .lost, kind: .android, link: .usb))?.contains("20 seconds") == true)
        XCTAssertTrue(text(item("A", .lost, kind: .android, link: .wifi))?.contains("10 seconds") == true)
    }

    func testMostUrgentDeviceSpeaks() {
        let rank: [TransmitterState] = [.denied, .failed, .checkDevice, .lost, .silent, .recovering, .starting, .ready, .extending, .asleep]
        for (i, state) in rank.enumerated() {
            let devices = rank[i...].reversed().map { item($0.word, $0) }
            XCTAssertEqual(ConnectHelp(devices).device?.state, state)
        }
        XCTAssertEqual(ConnectHelp([item("old"), item("new")]).device?.name, "new")
    }

    func testDismissedDeviceIsStillSpokenAbout() {
        let line = ConnectHelp([item("A"), item("B")], dismissed: "A")
        XCTAssertEqual(line.device?.name, "A")
        XCTAssertTrue(line.isDismissed)
        XCTAssertFalse(ConnectHelp([item("A"), item("B", .failed)], dismissed: "A").isDismissed, "B needs the line more")
        XCTAssertFalse(ConnectHelp([item("A", .failed)], dismissed: "A").isDismissed, "it is not let go yet")
    }

    func testCountStartsAtTwo() {
        XCTAssertNil(ConnectHelp.count([item("A", .extending)]))
        XCTAssertEqual(ConnectHelp.count([item("A", .extending), item("B"), item("C", .silent)]), "2 of 3 connected")
    }
}
