import XCTest

/// The settings sheet.
final class SettingsScreen: Screen {
    private var overlayToggle: XCUIElement { app.switches["Performance overlay"] }
    private var doneButton: XCUIElement { app.buttons["Done"] }

    @discardableResult
    func verify() -> Self {
        require(overlayToggle)
        require(doneButton)
        return self
    }

    func close() -> IdleScreen {
        require(doneButton).tap()
        XCTAssertTrue(doneButton.waitForNonExistence(timeout: 10), "settings sheet still open")
        return IdleScreen(app)
    }
}
