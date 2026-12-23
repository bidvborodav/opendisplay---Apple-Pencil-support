import XCTest

/// The Touch ID or password sheet macOS shows before it changes a switch.
/// The test can read and cancel it; only a person can confirm it.
final class AuthenticationSheet: Screen {
    private var message: XCUIElement {
        app.staticTexts.matching(NSPredicate(
            format: "value CONTAINS %@", "is trying to modify your system settings")).firstMatch
    }

    @discardableResult
    func verify() -> Self {
        require(message)
        require(app.buttons["Cancel"])
        let text = "\(message.value ?? "")"
        XCTContext.runActivity(named: "Read authentication sheet: \(text)") { _ in }
        return self
    }

    func cancel() {
        app.buttons["Cancel"].click()
        XCTAssertTrue(message.waitForNonExistence(timeout: 10), "Cancel did not close the sheet")
    }

    /// Waits while the person answers. It never types.
    func waitForPerson() {
        XCTAssertTrue(message.waitForNonExistence(timeout: 120),
                      "nobody answered Touch ID or the password sheet")
    }
}
