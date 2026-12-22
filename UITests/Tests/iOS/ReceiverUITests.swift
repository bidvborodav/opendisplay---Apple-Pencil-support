import XCTest

final class ReceiverUITests: XCTestCase {
    func testOpenAndCloseSettings() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-onboardingDismissed", "YES"]
        app.launch()

        IdleScreen(app)
            .verify()
            .openSettings()
            .verify()
            .close()
            .verify()
    }
}
