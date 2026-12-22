import XCTest

/// The receiver before a Mac connects.
final class IdleScreen: Screen {
    private var title: XCUIElement { app.staticTexts["OpenDisplay"] }
    private var settingsButton: XCUIElement { app.buttons["Settings & Help"] }

    @discardableResult
    func verify() -> Self {
        require(title)
        require(settingsButton)
        return self
    }

    /// The title belongs to the idle screen, so it goes once video is shown.
    func waitForStream(timeout: TimeInterval) -> Self {
        XCTAssertTrue(title.waitForNonExistence(timeout: timeout), "no video from the Mac")
        return self
    }

    func waitForStreamEnd() -> Self {
        XCTAssertTrue(title.waitForExistence(timeout: 60), "stream did not end")
        return self
    }

    func openSettings() -> SettingsScreen {
        require(settingsButton).tap()
        return SettingsScreen(app)
    }
}
