#if os(iOS)
import Network
import XCTest

/// Plays the Mac for the app on this simulator, over the real connection (PROTOCOL.md):
/// shows one picture, offers touch and typing, and keeps what the app sends.
final class FakeMac {
    private let queue = DispatchQueue(label: "fake-mac")
    private let connection = NWConnection(host: "127.0.0.1", port: 9000, using: .tcp)
    private let picture: Data
    private let typing: Bool
    // Only used on `queue`.
    private var received = Data()
    private var messages: [[String: Any]] = []
    private var pings: DispatchSourceTimer?

    init(typing: Bool = true) throws {
        self.typing = typing
        let clip = try XCTUnwrap(Bundle(for: FakeMac.self).url(forResource: "clip-320x180-30", withExtension: "h264"))
        picture = Self.firstPicture(of: try Data(contentsOf: clip))
    }

    /// Port 9000 of a simulator is the Mac's own. Another receiver there would get the test's messages.
    static func requireFreePort() throws {
        let listener = try NWListener(using: .tcp, on: 9000)
        let answer = XCTestExpectation(description: "port 9000")
        var free = false
        listener.newConnectionHandler = { $0.cancel() }
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready: free = true; listener.cancel()
            case .failed, .waiting: listener.cancel()
            case .cancelled: answer.fulfill()
            default: break
            }
        }
        listener.start(queue: DispatchQueue(label: "port"))
        _ = XCTWaiter.wait(for: [answer], timeout: 5)
        XCTAssertTrue(free, "port 9000 is in use: quit the other OpenDisplay receiver")
    }

    func connect() {
        connection.start(queue: queue)
        receive()
        XCTAssertTrue(wait { $0.contains { $0["type"] as? String == "hello" } }, "the app did not answer")
        send(["type": "welcome", "pv": 3])
        send(["type": "touchConfig", "enable": true, "typing": typing])
        send(picture)
        queue.sync {
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now() + 1, repeating: 1)   // the app hangs up after 5 seconds of silence
            timer.setEventHandler { [weak self] in self?.send(["type": "ping"]) }
            timer.resume()
            pings = timer
        }
    }

    func disconnect() {
        queue.sync { pings?.cancel() }
        connection.cancel()
    }

    // MARK: What the app sent

    /// Everything typed so far: text as it is, keys as <name>.
    var typed: String { queue.sync { Self.typed(messages) } }

    func verifyTyped(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        _ = wait { Self.typed($0) == text }
        XCTAssertEqual(typed, text, file: file, line: line)
    }

    func forget() { queue.sync { messages = [] } }

    /// Where the last finger landed, from the top (0) to the bottom (1) of the picture.
    func lastTouch() throws -> Double {
        XCTAssertTrue(wait { !Self.fingers($0).isEmpty }, "no finger arrived")
        return try XCTUnwrap(queue.sync { Self.fingers(messages).last })
    }

    private static func typed(_ messages: [[String: Any]]) -> String {
        messages.filter { $0["type"] as? String == "typing" }
            .map { $0["text"] as? String ?? "<\($0["key"] as? String ?? "?")>" }.joined()
    }

    private static func fingers(_ messages: [[String: Any]]) -> [Double] {
        messages.filter { $0["type"] as? String == "touches" }
            .compactMap { ($0["contacts"] as? [[String: Any]])?.first?["y"] as? Double }
    }

    private func wait(_ condition: @escaping ([[String: Any]]) -> Bool) -> Bool {
        let end = Date(timeIntervalSinceNow: 5)
        while !queue.sync(execute: { condition(messages) }) {
            guard Date() < end else { return false }
            Thread.sleep(forTimeInterval: 0.05)
        }
        return true
    }

    // MARK: The wire

    private func send(_ message: [String: Any]) { send(try! JSONSerialization.data(withJSONObject: message)) }

    private func send(_ payload: Data) {
        let length = withUnsafeBytes(of: UInt32(payload.count).bigEndian) { Data($0) }
        connection.send(content: length + payload, completion: .idempotent)
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { [weak self] data, _, done, error in
            guard let self else { return }
            received.append(data ?? Data())
            while received.count >= 4 {
                let length = received.prefix(4).reduce(0) { $0 << 8 | Int($1) }
                guard received.count >= 4 + length else { break }
                if let message = try? JSONSerialization.jsonObject(with: received.dropFirst(4).prefix(length)) {
                    messages.append(message as? [String: Any] ?? [:])
                }
                received = Data(received.dropFirst(4 + length))
            }
            if !done, error == nil { receive() }
        }
    }

    /// The first keyframe with its parameter sets. The clip also has 3-byte start codes, which the protocol forbids.
    private static func firstPicture(of clip: Data) -> Data {
        var picture = Data()
        var rest = clip[...]
        while let code = rest.range(of: Data([0, 0, 1])) {
            let unit = rest[code.upperBound...]
            guard let first = unit.first, first & 0x1F != 1 else { break }   // 1: the next picture
            let end = unit.range(of: Data([0, 0, 1]))?.lowerBound ?? unit.endIndex
            var body = Data(unit[..<end])
            while body.last == 0 { body.removeLast() }   // the first byte of a 4-byte start code
            picture += [0, 0, 0, 1] + body
            rest = clip[end...]
        }
        return picture
    }
}
#endif
