import Network
import XCTest

final class StaleServiceTests: XCTestCase {
    func testTheRecordNamesTheService() {
        let end: [UInt8] = [12] + Array("_opensidecar".utf8) + [4] + Array("_tcp".utf8) + [5] + Array("local".utf8) + [0]
        for name in ["Mÿr", "Mac mini 2.0", "MacBook 🔥"] {
            XCTAssertEqual(StaleService.record(name: name, type: "_opensidecar._tcp", domain: "local."),
                           [UInt8(name.utf8.count)] + Array(name.utf8) + end, name)
        }
    }

    func testANameThatIsNoLabelHasNoRecord() {
        let type = "_opensidecar._tcp"
        XCTAssertNil(StaleService.record(name: "", type: type, domain: "local."))
        XCTAssertNotNil(StaleService.record(name: String(repeating: "a", count: 63), type: type, domain: "local."))
        XCTAssertNil(StaleService.record(name: String(repeating: "ÿ", count: 32), type: type, domain: "local."))
    }

    @MainActor
    func testADialWithoutAnAnswerIsReported() async {
        let timedOut = expectation(description: "timed out")
        timedOut.assertForOverFulfill = false
        // On the loopback interface, but nobody has this address.
        let sender = sender(to: "127.0.0.2")
        sender.onDialTimedOut = { timedOut.fulfill() }
        let running = Task { try? await sender.start() }
        await fulfillment(of: [timedOut], timeout: 8)
        sender.stop()
        await running.value
    }

    @MainActor
    func testAFirstDialEndsWithItsReceiver() async {
        let gone = expectation(description: "gone")
        let sender = sender(to: "127.0.0.1")
        sender.onDisconnected = { gone.fulfill() }
        let running = Task { try? await sender.start() }
        sender.peerServiceWithdrawn()
        await fulfillment(of: [gone], timeout: 2)
        sender.stop()
        await running.value
    }

    @MainActor
    func testADeviceThatSleepsIsWaitedFor() async {
        let gone = expectation(description: "gone")
        gone.isInverted = true
        let sender = sender(to: "127.0.0.1", awaitingWake: true)
        sender.onDisconnected = { gone.fulfill() }
        let running = Task { try? await sender.start() }
        sender.peerServiceWithdrawn()
        await fulfillment(of: [gone], timeout: 1)
        sender.stop()
        await running.value
    }

    private func sender(to host: NWEndpoint.Host, awaitingWake: Bool = false) -> MacSender {
        MacSender(transport: .tcp(.hostPort(host: host, port: 9)), name: "StaleServiceTests", mode: .extend, awaitingWake: awaitingWake)
    }
}
