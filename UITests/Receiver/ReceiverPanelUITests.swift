import XCTest

final class ReceiverPanelUITests: XCTestCase {
    func testShowsPanel() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-SUEnableAutomaticChecks", "NO"]
        app.launch()

        ReceiverPanel(app).verify()
    }
}
