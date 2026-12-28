import Foundation

/// The virtual touch screen of one display. It lives in a helper program (`TouchHelper/`), because
/// only that carries the entitlement. Everything here runs on the queue of the session.
final class TouchSink {
    /// Off unless started with `-nativeTouch YES`.
    static var isEnabled: Bool { UserDefaults.standard.bool(forKey: "nativeTouch") }

    static let helper = Bundle.main.bundleURL
        .appendingPathComponent("Contents/Helpers/OpenDisplay Touch.app/Contents/MacOS/OpenDisplay Touch")

    /// Why this session gets no touch screen, or nil when it can have one.
    static func refusal(offered: Bool, enabled: Bool, os: OperatingSystemVersion, hasHelper: Bool) -> String? {
        if !enabled { return "not turned on" }
        if !offered { return "the receiver does not send every finger" }
        if (os.majorVersion, os.minorVersion) < (27, 4) { return "needs macOS 27.4" }
        return hasHelper ? nil : "this build has no touch helper"
    }

    /// The helper ended by itself, so another one would fail as well.
    private(set) var failed = false

    private let queue: DispatchQueue
    private let announce: (Bool) -> Void
    private let process = Process()
    private let input = Pipe()
    private let output = Pipe()
    private var ready = false
    private var linked: Bool
    private var paused = false
    private var announced = false
    private var running = false
    private var whenEnded: [() -> Void] = []
    private var closing = false

    /// Lines that the helper has not taken yet.
    private var waiting: [(ids: Set<Int>, line: String)] = []
    private var stuckSince: Date?

    /// `linked`: the receiver has said hello on the current connection.
    /// `announce` tells it to send every finger, or to go back to the old way.
    init(displayUUID: String, helper: URL = TouchSink.helper, queue: DispatchQueue, linked: Bool,
         announce: @escaping (Bool) -> Void) {
        self.queue = queue
        self.linked = linked
        self.announce = announce
        process.executableURL = helper
        process.arguments = [displayUUID]
        process.standardInput = input
        process.standardOutput = output
        let write = input.fileHandleForWriting.fileDescriptor
        // Without this, writing to a helper that has died ends OpenDisplay.
        _ = fcntl(write, F_SETNOSIGPIPE, 1)
        _ = fcntl(write, F_SETFL, fcntl(write, F_GETFL) | O_NONBLOCK)
        output.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil; return }
            queue.async { self.answer(String(decoding: data, as: UTF8.self)) }
        }
        process.terminationHandler = { _ in queue.async { self.ended() } }
        do {
            try process.run()
            running = true
        } catch {
            Log.info("touch helper did not start: \(error.localizedDescription)")
            output.fileHandleForReading.readabilityHandler = nil
            process.terminationHandler = nil
            failed = true
        }
    }

    /// The connection is up and the receiver has said hello, or it is gone.
    func setLinked(_ linked: Bool) {
        self.linked = linked
        update()
    }

    /// While the display changes, no finger may be down.
    func setPaused(_ paused: Bool) {
        self.paused = paused
        update()
    }

    func send(_ fingers: [TouchFinger]) {
        guard announced else { return }
        write(fingers)
    }

    /// Lift all fingers and take the touch screen away. The display may go once `done` is called.
    func close(then done: @escaping () -> Void) {
        guard running else { return done() }
        whenEnded.append(done)
        guard !closing else { return }
        update(closing: true)
        try? input.fileHandleForWriting.close() // the helper lifts what is still down, and ends
        waiting = []
        queue.asyncAfter(deadline: .now() + 2) { self.kill() }
    }

    private func answer(_ text: String) {
        Log.info("touch helper: \(text.trimmingCharacters(in: .whitespacesAndNewlines))")
        if text.hasPrefix("ready") { ready = true }
        update()
    }

    private func ended() {
        running = false
        ready = false
        if !closing {
            failed = true
            Log.info("touch helper ended: \(process.terminationStatus)")
        }
        update()
        whenEnded.forEach { $0() }
        whenEnded = []
    }

    private func update(closing: Bool = false) {
        if closing { self.closing = true }
        let on = ready && linked && !paused && !self.closing
        guard on != announced else { return }
        announced = on
        if !on { write([]) }
        if linked { announce(on) }
    }

    // MARK: Writing without ever waiting

    private func write(_ fingers: [TouchFinger]) {
        guard running else { return }
        let ids = Set(fingers.map(\.id))
        // A finger that only moved needs just its newest place. A landing or a lift always gets through.
        if waiting.count > 1, waiting[waiting.count - 1].ids == ids, waiting[waiting.count - 2].ids == ids {
            waiting.removeLast()
        }
        waiting.append((ids, TouchFinger.line(fingers) + "\n"))
        if stuckSince == nil { flush() }
    }

    private func flush() {
        guard running, !closing || stuckSince == nil else { return }
        while let next = waiting.first {
            let bytes = Array(next.line.utf8) // shorter than PIPE_BUF, so written whole or not at all
            if Darwin.write(input.fileHandleForWriting.fileDescriptor, bytes, bytes.count) == bytes.count {
                waiting.removeFirst()
                stuckSince = nil
                continue
            }
            guard errno == EAGAIN else { waiting = []; return } // it has died; `ended` follows
            let since = stuckSince ?? Date()
            stuckSince = since
            if Date().timeIntervalSince(since) > 1 {
                Log.info("touch helper takes no input")
                return kill()
            }
            queue.asyncAfter(deadline: .now() + 0.005) { if !self.closing { self.flush() } }
            return
        }
    }

    private func kill() {
        if running { Darwin.kill(process.processIdentifier, SIGKILL) }
    }
}
