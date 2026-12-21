import XCTest

/// Waits for the Mac sender: run with `pnpm test:ui:e2e`.
final class EndToEndUITests: XCTestCase {
    func testReceivesStream() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDismissed", "YES"]
        app.launch()

        IdleScreen(app)
            .verify()
            .waitForStream(timeout: 180)
            .waitForStreamEnd()
            .verify()
    }
}
