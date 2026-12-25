import Network
import ScreenCaptureKit
import XCTest

/// Screen recording was turned off while the app runs. Plays back what macOS 27.4 did on 2026-12-25: the running
/// process still reads "allowed", and each new picture is refused with -3801. No display and no capture is made.
@MainActor
final class CaptureRefusedTests: XCTestCase {
    /// As it came from ScreenCaptureKit.
    private let refusal = NSError(domain: "com.apple.ScreenCaptureKit.SCStreamErrorDomain", code: -3801)
    private let hello = #"{"type":"hello","pixelsWide":1206,"pixelsHigh":2622,"scale":3,"device":"iPhone"}"#
    private let rotated = #"{"type":"hello","pixelsWide":2622,"pixelsHigh":1206,"scale":3,"device":"iPhone"}"#
    private var phases: [SessionPhase] = []
    private var statuses: [String] = []
    private var ended = 0
    private var asked = 0

    /// `off`: what a fresh process says about the permission.
    private func sender(_ mode: CaptureMode, port: NWEndpoint.Port = 9, error: NSError? = nil, off: Bool?) -> MacSender {
        let sender = MacSender(transport: .tcp(.hostPort(host: "127.0.0.1", port: port)), name: "CaptureRefusedTests", mode: mode)
        let error = error ?? refusal
        sender.mayRecord = { true }
        sender.shareableContent = { [weak self] in
            await MainActor.run { self?.asked += 1 }
            throw error
        }
        sender.onPhase = { [weak self] in self?.phases.append($0) }
        sender.onStatus = { [weak self] in self?.statuses.append($0) }
        sender.onDisconnected = { [weak self] in self?.ended += 1 }
        if let off { sender.onCaptureRefused = { off } }
        return sender
    }

    private func info(_ json: String) throws -> PhoneInfo { try JSONDecoder().decode(PhoneInfo.self, from: Data(json.utf8)) }

    /// Plugging in, a wake and a change of mode all start like this.
    func testAStartIsRefusedOnceAndMakesNoDisplay() async throws {
        for mode in [CaptureMode.extend, .mirror] {
            asked = 0
            let phone = try await FakePhone(hello: hello)
            let sender = sender(mode, port: phone.port, off: true)
            do {
                try await sender.start()
                XCTFail("\(mode) started")
            } catch {
                XCTAssertEqual((error as NSError).code, -3801, "\(mode) keeps the reason: \(error)")
                let refused = await sender.isRefused(error)
                XCTAssertTrue(refused, "\(mode)")
            }
            XCTAssertEqual(asked, 1, "\(mode) tried again")
            sender.stop()
            phone.stop()
        }
    }

    func testARotationEndsTheSessionWithoutAnotherTry() async throws {
        let sender = sender(.extend, off: true)
        await sender.reconfigureForTesting(try info(rotated))
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertEqual(ended, 1)
        XCTAssertEqual(asked, 1)
        XCTAssertFalse(phases.contains(.failed(appNotOpened: false)), "\(phases)")
        XCTAssertFalse(statuses.contains { $0.contains("failed") }, "\(statuses)")
        sender.stop()
    }

    /// The permission is on, or the old sender runs, which has no check: this stays an ordinary failure.
    func testAnotherFailureDoesNotEndTheSession() async throws {
        let other = NSError(domain: refusal.domain, code: SCStreamError.internalError.rawValue)
        for (error, off) in [(refusal, false), (refusal, nil), (other, true)] as [(NSError, Bool?)] {
            (phases, ended) = ([], 0)
            let sender = sender(.extend, error: error, off: off)
            await sender.reconfigureForTesting(try info(rotated))
            try await Task.sleep(for: .milliseconds(300))
            XCTAssertEqual(ended, 0, "\(error.code) \(String(describing: off))")
            XCTAssertEqual(phases.last, .failed(appNotOpened: false))
            sender.stop()
        }
    }
}

/// Says hello to whoever connects, like the iPhone app.
private final class FakePhone {
    private let listener: NWListener
    private var held: NWConnection?
    var port: NWEndpoint.Port { listener.port! }

    @MainActor init(hello: String) async throws {
        listener = try NWListener(using: .tcp, on: .any)
        listener.newConnectionHandler = { [weak self] connection in
            self?.held = connection
            connection.start(queue: .main)
            let data = Data(hello.utf8)
            connection.send(content: withUnsafeBytes(of: UInt32(data.count).bigEndian) { Data($0) } + data, completion: .idempotent)
        }
        let listening = XCTestExpectation(description: "listening")
        listener.stateUpdateHandler = { if case .ready = $0 { listening.fulfill() } }
        listener.start(queue: .main)
        guard await XCTWaiter().fulfillment(of: [listening], timeout: 5) == .completed else { throw CancellationError() }
    }

    func stop() {
        held?.cancel()
        listener.cancel()
    }
}
