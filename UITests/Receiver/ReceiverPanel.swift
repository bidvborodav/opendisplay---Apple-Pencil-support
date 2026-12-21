import XCTest

/// The Mac receiver's control panel.
final class ReceiverPanel: Screen {
    private var window: XCUIElement { app.windows["OpenDisplay Receiver"] }

    func verify() {
        require(window)
        require(window.staticTexts["OpenDisplay Receiver"])
        require(window.textFields.firstMatch)
        require(window.staticTexts["Shared mouse and keyboard"])
        require(window.staticTexts["Performance overlay"])
        XCTAssertEqual(window.switches.count, 2)
        require(window.staticTexts["Waiting for a Mac to connect"])
        require(window.buttons["Logs"])
        require(window.buttons["Quit"])
    }
}
