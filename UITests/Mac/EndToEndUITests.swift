import XCTest

/// Needs the iOS app waiting in the Simulator: run with `pnpm test:ui:e2e`.
final class EndToEndUITests: XCTestCase {
    func testStreamsToSimulator() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = SenderWindow.testArguments
            + ["-host", "127.0.0.1", "-port", "9000"]
        app.launch()

        let window = SenderWindow(app)
            .verify()
            .connectManual("127.0.0.1:9000")
            .verifyStreaming()
        // Long enough for the iOS side to see video.
        Thread.sleep(forTimeInterval: 10)
        _ = window.disconnect()
    }
}
