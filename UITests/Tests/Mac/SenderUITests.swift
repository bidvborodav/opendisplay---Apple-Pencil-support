import XCTest

final class SenderUITests: XCTestCase {
    func testShowsControlWindow() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = SenderWindow.testArguments
        app.launch()

        SenderWindow(app).verify()
    }
}
