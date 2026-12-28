import XCTest

/// Stand-ins for the helper: small shell scripts. No touch screen is made.
final class TouchSinkTests: XCTestCase {
    private let queue = DispatchQueue(label: "TouchSinkTests")
    private var folder: URL!
    private var announced: [Bool] = []   // on `queue`

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("TouchSinkTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() { try? FileManager.default.removeItem(at: folder) }

    private var heard: String { (try? String(contentsOf: folder.appendingPathComponent("heard"), encoding: .utf8)) ?? "" }

    private func sink(_ script: String, linked: Bool = true) throws -> TouchSink {
        let helper = folder.appendingPathComponent("helper")
        try "#!/bin/sh\ncd '\(folder.path)'\n\(script)\n".write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)
        return queue.sync {
            TouchSink(displayUUID: "UUID", helper: helper, queue: queue, linked: linked) { self.announced.append($0) }
        }
    }

    private let listens = "echo ready; cat > heard; echo end >> heard"

    private func wait(_ what: String, seconds: Double = 5, _ condition: () -> Bool) {
        let end = Date().addingTimeInterval(seconds)
        while !condition(), Date() < end { usleep(5000) }
        XCTAssertTrue(condition(), what)
    }

    private func waitFor(_ expected: [Bool], _ what: String = "") {
        wait("\(what) \(queue.sync { announced })") { queue.sync { announced } == expected }
    }

    private func close(_ sink: TouchSink) {
        let closed = expectation(description: "closed")
        queue.sync { sink.close { closed.fulfill() } }
        wait(for: [closed], timeout: 5)
    }

    private func fingers(_ ids: Int...) -> [TouchFinger] { ids.map { .init(id: $0, x: 0.5, y: 0.25) } }

    func testFingersReachAHelperThatIsReady() throws {
        let sink = try sink(listens)
        waitFor([true])
        queue.sync { sink.send(fingers(7)) }
        close(sink)
        XCTAssertEqual(heard, "7,0.50000,0.25000\n\nend\n", "the finger, its lift, and the closed input")
        XCTAssertEqual(queue.sync { announced }, [true, false])
        XCTAssertFalse(sink.failed)
    }

    func testNothingIsAnnouncedBeforeTheHelperIsReady() throws {
        let sink = try sink("sleep 0.3; \(listens)")
        queue.sync { sink.send(fingers(1)) }
        XCTAssertEqual(queue.sync { announced }, [])
        waitFor([true])
        close(sink)
        XCTAssertEqual(heard, "\nend\n")
    }

    func testAHelperThatFailsIsNeverAnnounced() throws {
        let sink = try sink("echo 'failed no permission'; exit 3")
        wait("failed") { queue.sync { sink.failed } }
        XCTAssertEqual(queue.sync { announced }, [])
        close(sink)
    }

    func testAMissingHelperFails() {
        let sink = queue.sync {
            TouchSink(displayUUID: "UUID", helper: folder.appendingPathComponent("none"), queue: queue, linked: true) {
                self.announced.append($0)
            }
        }
        XCTAssertTrue(sink.failed)
        close(sink)
    }

    func testTheFingersLiftWhileTheDisplayChanges() throws {
        let sink = try sink(listens)
        waitFor([true])
        queue.sync {
            sink.send(fingers(1))
            sink.setPaused(true)
            sink.send(fingers(1))
            sink.setPaused(false)
        }
        XCTAssertEqual(queue.sync { announced }, [true, false, true])
        close(sink)
        XCTAssertEqual(heard, "1,0.50000,0.25000\n\n\nend\n")
    }

    func testALostConnectionLiftsAndTheNextHelloAnnouncesAgain() throws {
        let sink = try sink(listens)
        waitFor([true])
        queue.sync {
            sink.send(fingers(1))
            sink.setLinked(false)
        }
        XCTAssertEqual(queue.sync { announced }, [true], "nobody is there to tell")
        wait("lifted") { heard == "1,0.50000,0.25000\n\n" }
        queue.sync { sink.setLinked(true) }
        XCTAssertEqual(queue.sync { announced }, [true, true])
        close(sink)
    }

    func testAHelperThatDiesTurnsNativeTouchOff() throws {
        let sink = try sink("echo ready; read line; exit 1")
        waitFor([true])
        // Writing to a dead helper must not end this process.
        for _ in 0..<200 {
            queue.sync { sink.send(fingers(1)) }
            usleep(1000)
        }
        waitFor([true, false])
        XCTAssertTrue(sink.failed)
        close(sink)
    }

    func testAHelperThatStopsReadingIsEnded() throws {
        let sink = try sink("echo ready; exec sleep 30")
        waitFor([true])
        let start = Date()
        queue.sync { for i in 0..<20_000 { sink.send(fingers(i % 2)) } }
        XCTAssertLessThan(Date().timeIntervalSince(start), 1, "sending never waits")
        waitFor([true, false])
        XCTAssertTrue(sink.failed)
    }

    func testAHelperThatDoesNotEndIsEndedByForce() throws {
        let sink = try sink("echo ready; exec sleep 30")
        waitFor([true])
        let start = Date()
        close(sink)
        XCTAssertLessThan(Date().timeIntervalSince(start), 3)
        XCTAssertFalse(sink.failed)
    }

    func testWhoGetsATouchScreen() {
        func refusal(offered: Bool = true, enabled: Bool = true, minor: Int = 4, helper: Bool = true) -> String? {
            TouchSink.refusal(offered: offered, enabled: enabled,
                              os: .init(majorVersion: 27, minorVersion: minor, patchVersion: 0), hasHelper: helper)
        }
        XCTAssertNil(refusal())
        XCTAssertNotNil(refusal(offered: false))
        XCTAssertNotNil(refusal(enabled: false))
        XCTAssertNotNil(refusal(minor: 3))
        XCTAssertNotNil(refusal(helper: false))
    }

    // MARK: The message

    func testTheMessageListsTheFingers() throws {
        let json = #"{"type":"touches","contacts":[{"id":7,"x":0.25,"y":1},{"id":9,"x":0,"y":0.5}]}"#
        let message = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        let fingers = [TouchFinger(id: 7, x: 0.25, y: 1), TouchFinger(id: 9, x: 0, y: 0.5)]
        XCTAssertEqual(TouchFinger.list(from: message), fingers)
        XCTAssertEqual(TouchFinger.list(from: ["contacts": [[String: Any]]()]), [])
        XCTAssertEqual(TouchFinger.list(from: ["contacts": fingers.map(\.contact)]), fingers)
        XCTAssertEqual(TouchFinger.parse(TouchFinger.line(fingers)), fingers)
    }

    func testAMalformedMessageIsRefused() {
        XCTAssertNil(TouchFinger.list(from: [:]))
        XCTAssertNil(TouchFinger.list(from: ["phase": "began", "points": []]), "the fields of another branch")
        XCTAssertNil(TouchFinger.list(from: ["contacts": [["id": 7, "x": 0.25]]]))
        XCTAssertNil(TouchFinger.list(from: ["contacts": [["id": 7, "x": 0, "y": 0], ["id": 7, "x": 1, "y": 1]]]))
    }
}
