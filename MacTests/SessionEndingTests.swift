import Network
import XCTest

/// PROTOCOL.md 6.2, `ending`. Nothing here sends a hello, so no display is made.
final class SessionEndingTests: XCTestCase {
    func testOnlyAPersonAndASettingAreAnnounced() {
        let announced: [(SessionEnd, SessionEnding?)] = [
            (.asked, .ended), (.restart, .restart), (.closed, nil), (.gone, nil), (.retried, nil), (.asleep, nil), (.replaced, nil),
        ]
        for (end, ending) in announced { XCTAssertEqual(end.ending, ending, "\(end)") }
    }

    func testTheMessageIsReadBack() throws {
        for ending in [SessionEnding.ended, .restart] {
            let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(ending.message.utf8)) as? [String: Any])
            XCTAssertEqual(object["type"] as? String, WireMessage.ending)
            XCTAssertEqual(SessionEnding(message: object), ending)
        }
    }

    func testAnUnknownReasonIsNil() {
        XCTAssertNil(SessionEnding(message: ["type": "ending"]))
        XCTAssertNil(SessionEnding(message: ["type": "ending", "why": "later"]))
        XCTAssertNil(SessionEnding(message: ["type": "ending", "why": 1]))
    }

    @MainActor
    func testTheReasonArrivesBeforeTheConnectionCloses() async throws {
        for ending in [SessionEnding.ended, .restart] {
            let types = try await heard { $0.stop(saying: ending) }
            XCTAssertEqual(types.last, "ending \(ending.rawValue)")
        }
    }

    @MainActor
    func testAnyOtherEndSaysNothing() async throws {
        let types = try await heard { $0.stop() }
        XCTAssertFalse(types.contains { $0.hasPrefix("ending") }, "\(types)")
    }

    /// A move to another connection is no end.
    @MainActor
    func testAMoveSaysNothing() async throws {
        let types = try await heard { sender in
            sender.switchTransport(to: .tcp(.hostPort(host: "127.0.0.1", port: 9)))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { sender.stop() }
        }
        XCTAssertFalse(types.contains { $0.hasPrefix("ending") }, "\(types)")
    }

    @MainActor
    func testAGoodbyeIsSentWithoutAnEnd() async throws {
        let said = expectation(description: "said")
        let types = try await heard { sender in
            sender.sayGoodbye {
                said.fulfill()
                DispatchQueue.main.async { sender.stop() }
            }
        }
        await fulfillment(of: [said], timeout: 1)
        XCTAssertEqual(types.last, "ending ended")
    }

    @MainActor
    func testWithoutAConnectionNothingWaits() async {
        let sender = MacSender(transport: .tcp(.hostPort(host: "127.0.0.1", port: 9)), name: "SessionEndingTests", mode: .extend)
        let said = expectation(description: "said")
        sender.sayGoodbye { said.fulfill() }
        await fulfillment(of: [said], timeout: 0.2)
        let start = Date()
        sender.stop(saying: .ended)
        XCTAssertLessThan(Date().timeIntervalSince(start), 0.1)
    }

    /// Everything a receiver hears until the connection closes.
    @MainActor
    private func heard(_ act: @escaping @MainActor (MacSender) -> Void) async throws -> [String] {
        let listening = expectation(description: "listening"), connected = expectation(description: "connected")
        let closed = expectation(description: "closed")
        let listener = try NWListener(using: .tcp, on: .any)
        var bytes = Data(), connection: NWConnection?
        func read(_ conn: NWConnection) {
            conn.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { data, _, isComplete, error in
                bytes += data ?? Data()
                if isComplete || error != nil { closed.fulfill() } else { read(conn) }
            }
        }
        listener.stateUpdateHandler = { if case .ready = $0 { listening.fulfill() } }
        listener.newConnectionHandler = { conn in
            MainActor.assumeIsolated {
                connection = conn
                conn.stateUpdateHandler = { if case .ready = $0 { connected.fulfill() } }
                conn.start(queue: .main)
                read(conn)
            }
        }
        listener.start(queue: .main)
        await fulfillment(of: [listening], timeout: 5)
        let sender = MacSender(transport: .tcp(.hostPort(host: "127.0.0.1", port: listener.port!)),
                               name: "SessionEndingTests", mode: .extend)
        let running = Task { try? await sender.start() }
        await fulfillment(of: [connected], timeout: 5)
        try await Task.sleep(for: .milliseconds(200))   // the sender sees the connection too
        act(sender)
        await fulfillment(of: [closed], timeout: 5)
        listener.cancel()
        connection?.cancel()
        await running.value
        return messages(in: bytes)
    }

    private func messages(in bytes: Data) -> [String] {
        var rest = bytes[...], found: [String] = []
        while rest.count >= 4 {
            let size = rest.prefix(4).reduce(0) { $0 << 8 | Int($1) }
            let object = try? JSONSerialization.jsonObject(with: Data(rest.dropFirst(4).prefix(size))) as? [String: Any]
            rest = rest.dropFirst(4 + size)
            if let type = object?["type"] as? String { found.append([type, object?["why"] as? String].compactMap { $0 }.joined(separator: " ")) }
        }
        return found
    }
}
