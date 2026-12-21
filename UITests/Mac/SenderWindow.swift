import XCTest

/// The sender's control window (Dock presentation).
final class SenderWindow: Screen {
    static let testArguments = ["-presentation", "dock", "-autostart", "NO",
                                "-SUEnableAutomaticChecks", "NO"]

    private var window: XCUIElement { app.windows["OpenDisplay"] }
    private var quitButton: XCUIElement { window.buttons["Quit"] }
    private var disconnectAllButton: XCUIElement { window.buttons["Disconnect All"] }

    @discardableResult
    func verify() -> Self {
        require(window)
        require(window.staticTexts["OpenDisplay"])
        require(window.radioButtons["Extend"])
        require(window.radioButtons["Mirror"])
        require(window.staticTexts["Quality"])
        require(window.staticTexts["Show app in"])
        require(window.staticTexts["Screen Recording"])
        require(window.staticTexts["Accessibility"])
        require(quitButton)
        return self
    }

    /// Connect the row of the `-host`/`-port` endpoint, and no other device.
    func connectManual(_ endpoint: String) -> Self {
        let row = require(window.staticTexts["Manual (\(endpoint))"])
        let buttons = window.buttons.matching(identifier: "Connect").allElementsBoundByIndex
        let nearest = buttons.min {
            abs($0.frame.midY - row.frame.midY) < abs($1.frame.midY - row.frame.midY)
        }
        XCTAssertNotNil(nearest, "no Connect button")
        nearest?.click()
        return self
    }

    func verifyStreaming() -> Self {
        let streaming = text(beginningWith: "Extending")
        XCTAssertTrue(streaming.waitForExistence(timeout: 30),
                      text(beginningWith: "Screen Recording permission needed").exists
                          ? "Grant Screen Recording to “OpenDisplay UITest” in System Settings, then run again"
                          : "no stream started")
        return self
    }

    func disconnect() -> Self {
        require(disconnectAllButton).click()
        XCTAssertTrue(disconnectAllButton.waitForNonExistence(timeout: 10), "still connected")
        require(window.staticTexts["Idle"])
        return self
    }

    private func text(beginningWith prefix: String) -> XCUIElement {
        window.staticTexts.matching(
            NSPredicate(format: "value BEGINSWITH %@ OR label BEGINSWITH %@", prefix, prefix)
        ).firstMatch
    }
}
