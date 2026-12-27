import XCTest

/// A display goes only after the capture that shows it has ended.
@MainActor
final class DisplayRemovalTests: XCTestCase {
    private final class Display {}

    func testTheDisplayStaysUntilTheCaptureEnds() async throws {
        weak var display: Display?
        var captureEnded: (() -> Void)?
        do {
            let made = Display()
            display = made
            MacSender.keep(made, until: { captureEnded = $0 }, atMost: 30)
        }
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertNotNil(display)
        captureEnded?()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertNil(display)
    }

    func testACaptureThatNeverAnswersDoesNotKeepTheDisplay() async throws {
        weak var display: Display?
        do {
            let made = Display()
            display = made
            MacSender.keep(made, until: { _ in }, atMost: 0.1)
        }
        XCTAssertNotNil(display)
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertNil(display)
    }
}
