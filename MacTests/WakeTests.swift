import Network
import XCTest

final class WakeTests: XCTestCase {
    func testWhatProvesASleepingDeviceAwake() {
        func awake(_ type: String, _ device: String?, _ since: TimeInterval) -> Bool {
            MacSender.provesAwake(type, device: device, sinceSleep: since)
        }
        for device in ["iPhone", "iPad"] {
            XCTAssertFalse(awake("hello", device, 1), "its app listens again while it locks")
            XCTAssertFalse(awake("ping", device, 30))
            XCTAssertTrue(awake("kf", device, 1))
            XCTAssertTrue(awake("touch", device, 1))
            XCTAssertTrue(awake("touches", device, 1))
            XCTAssertTrue(awake("typing", device, 1))
            XCTAssertTrue(awake("hello", device, 40))
            XCTAssertTrue(awake("ping", device, 40))
        }
        XCTAssertTrue(awake("hello", "Mac", 1))
        XCTAssertTrue(awake("hello", nil, 1))
        XCTAssertFalse(awake("sleeping", "iPad", 60))
    }

    func testOnlyAnIPhoneOrIPadKeepsItsDisplayAfterItsAppQuits() {
        XCTAssertTrue(MacSender.outlivesQuit(device: "iPhone"))
        XCTAssertTrue(MacSender.outlivesQuit(device: "iPad"))
        for device in ["Mac", "Android", nil] {
            XCTAssertFalse(MacSender.outlivesQuit(device: device))
        }
    }

    /// When WindowServer dies, macOS 27.4 calls the handler with one argument and
    /// leaves garbage where a second would be: 6 in the crash of 2026-12-26.
    func testTheDisplayGoneHandlerIgnoresWhatMacOSPasses() throws {
        typealias RawHandler = @convention(block) (UInt, UInt) -> Void
        let descriptor = CGVirtualDisplayDescriptor()
        var called = false
        VirtualDisplay.onTermination(of: descriptor) { called = true }
        let handler = try XCTUnwrap(descriptor.value(forKey: "terminationHandler"))
        unsafeBitCast(handler as AnyObject, to: RawHandler.self)(0, 6)
        XCTAssertTrue(called)
    }

    @MainActor
    func testALockedIPadThatGreetsStaysAsleep() async throws {
        let greeted = expectation(description: "hello arrived")
        let listening = expectation(description: "listening")
        let listener = try NWListener(using: .tcp, on: .any)
        var held: NWConnection?
        listener.stateUpdateHandler = { if case .ready = $0 { listening.fulfill() } }
        listener.newConnectionHandler = { conn in
            held = conn
            conn.start(queue: .main)
            let hello = Data(#"{"type":"hello","pixelsWide":1668,"pixelsHigh":2388,"scale":2,"device":"iPad"}"#.utf8)
            conn.send(content: withUnsafeBytes(of: UInt32(hello.count).bigEndian) { Data($0) } + hello,
                      completion: .idempotent)
        }
        listener.start(queue: .main)
        await fulfillment(of: [listening], timeout: 5)

        let sender = MacSender(transport: .tcp(.hostPort(host: "127.0.0.1", port: listener.port!)),
                               name: "WakeTests", mode: .extend, awaitingWake: true)
        var statuses: [String] = []
        sender.onStatus = { statuses.append($0) }
        sender.onHello = { _ in greeted.fulfill() }
        let running = Task { try? await sender.start() }
        await fulfillment(of: [greeted], timeout: 5)
        held?.cancel()   // iOS suspends the app
        try await Task.sleep(for: .seconds(1))
        sender.stop()
        listener.cancel()
        await running.value

        XCTAssertFalse(statuses.contains { $0.hasPrefix("Connected") || $0.hasPrefix("Connection lost") }, "\(statuses)")
    }
}
