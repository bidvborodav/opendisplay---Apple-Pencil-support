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
        }
    }

    func testTheMapHasPagesOfFive() {
        let seven = (1...7).map { item("\($0)") }
        XCTAssertEqual(ConnectMap.shown(seven, page: 1).map(\.name), ["6", "7"])
        XCTAssertEqual(ConnectMap.page(of: "7", in: seven), 1)
        XCTAssertEqual(ConnectMap.clamped(1, count: 5), 0, "the sixth left")
        XCTAssertEqual(ConnectMap.clamped(1, count: 0), 0)
        let connected = ConnectMap.order(seven.map { $0.name == "7" ? item("7", .starting) : $0 })
        XCTAssertEqual(ConnectMap.page(of: "7", in: connected), 0)
    }

    func testOneDeviceIsFilled() {
        func hint(_ near: [DeviceItem]) -> String? { ConnectMap.hint(near, of: near) }
        XCTAssertEqual(hint([item("a", .extending), item("b"), item("c")]), "b")
        XCTAssertEqual(hint([item("a"), item("b", .denied)]), "b")
        XCTAssertNil(hint([item("a"), item("b", .starting)]), "one at a time")
        XCTAssertNil(hint([item("a", .denied, trouble: .reopen), item("b")]), "a key says what to do")
        XCTAssertNil(hint([item("a", .failed)]))
    }

    // MARK: a press

    func testOnlyAReadyDeviceConnects() {
        XCTAssertEqual(TransmitterState.allCases.filter(\.connectsOnPress), [.ready, .denied])
    }

    func testADoubleClickIsOnePress() {
        var gate = PressGate()
        XCTAssertTrue(gate.accepts(at: 10))
        XCTAssertFalse(gate.accepts(at: 10.39))
        XCTAssertTrue(gate.accepts(at: 10.8))
    }

    // MARK: strip

    func testTheStripSpeaksOnlyWhenThereIsSomethingToDo() {
        XCTAssertEqual(ConnectStrip.line(for: [])?.text, "open OpenDisplay on another mac and choose receiver.")
        XCTAssertEqual(ConnectStrip.line(for: [item("A", .failed)]), StripLine(.bad, "A did not connect. press here to fix it."))
        let speaks: [TransmitterState] = [.denied, .failed, .checkDevice, .silent, .sharing]
        for state in TransmitterState.allCases {
            XCTAssertEqual(ConnectStrip.line(for: [item("A", state)]) != nil, speaks.contains(state), "\(state)")
        }
    }

    func testTheMostUrgentDeviceSpeaks() {
        let rank: [TransmitterState] = [.denied, .failed, .checkDevice, .silent, .sharing]
        for (i, state) in rank.enumerated() {
            XCTAssertEqual(ConnectStrip.device(in: rank[i...].reversed().map { item($0.word, $0) })?.state, state)
        }
        XCTAssertEqual(ConnectStrip.device(in: [item("first", .failed), item("second", .failed)])?.name, "first")
    }

    func testTroubleHasItsOwnSentence() {
        XCTAssertEqual(ConnectStrip.line(for: [item("A", .checkDevice, trouble: .locked)])?.picture, .lock)
        XCTAssertEqual(ConnectStrip.line(for: [item("A", .denied, trouble: .reopen)])?.picture, .again)
        XCTAssertEqual(item("A", .failed, trouble: .appNotOpened).says?.hasPrefix("OpenDisplay did not open. install it on A."), true)
        XCTAssertEqual(item("A", .failed, link: .wifi).says?.contains("same wifi"), true)
    }

    func testAndroidOnUsbHasLongerToComeBack() {
        XCTAssertEqual(item("A", .lost, kind: .android, link: .usb).says?.contains("20 seconds"), true)
        XCTAssertEqual(item("A", .lost, kind: .android, link: .wifi).says?.contains("10 seconds"), true)
    }

    func testALongNameIsCutInTheMiddle() {
        XCTAssertEqual("Spare Mac".short(), "Spare Mac")
        let name = "Alexandra's 16-inch MacBook Pro in the studio"
        XCTAssertEqual(name.short(), "Alexandra's…the studio")
        XCTAssertEqual(name.short(12), "Alexan…tudio")
        for most in [12, 24] { XCTAssertLessThanOrEqual(name.short(most).count, most) }
    }

    func testCountStartsAtTwo() {
        XCTAssertNil(ConnectStrip.count([item("A", .extending)]))
        XCTAssertEqual(ConnectStrip.count([item("A", .extending), item("B"), item("C", .silent)]), "2 of 3 connected")
    }
}
