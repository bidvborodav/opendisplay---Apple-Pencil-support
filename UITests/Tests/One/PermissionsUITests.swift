import XCTest

/// Page 3 with sample answers.
final class PermissionsUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    func testOneAfterTheOther() {
        open("permissions-27.3-missing")
        let warning = app.staticTexts["2. choose Override System Protections, not Choose Apps."]
        XCTAssertFalse(warning.exists, "steps only for the next permission")
        press("grant…, screen & system audio recording")
        expect("pressed grant…")
        XCTAssertTrue(app.staticTexts["allowed"].exists)
        XCTAssertTrue(warning.waitForExistence(timeout: 3))
        shot(app, "permissions, steps")
        press("open settings, system & app protection override")
        expect("pressed open settings")
        XCTAssertTrue(warning.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["open settings, local network"].exists, "unknown keeps its key")
    }

    func testResetAndRelaunch() {
        open("permissions-26-lost")
        XCTAssertTrue(app.staticTexts["reset removes the old entry, then you allow it again."].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["grant…, accessibility"].exists, "the main key stays")
        press("reset entry, accessibility")
        expect("pressed reset entry")
        press("grant…, accessibility")
        expect("pressed grant…")
        app.terminate()
        open("permissions-26-relaunch")
        press("relaunch, screen & system audio recording")
        expect("pressed relaunch")
    }

    func testResetAfterAFailedTry() {
        open("permissions-27.3-tried-next")
        let question = app.staticTexts["already on in System Settings, but still not working? reset removes the old entry, then you allow it again."]
        XCTAssertTrue(question.waitForExistence(timeout: 3))
        shot(app, "permissions, tried")
        press("reset entry, system & app protection override")
        expect("pressed reset entry")
        XCTAssertTrue(question.waitForNonExistence(timeout: 3), "a reset starts again")
        XCTAssertTrue(app.buttons["open settings, system & app protection override"].exists)
    }

    func testPermissionsPageInLightAndDark() {
        open("permissions-27.3-next")
        inLightAndDark { appearance, _ in shot(app, "permissions, \(appearance)") }
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-ui", "v2", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
    }

    private func press(_ key: String) {
        XCTAssertTrue(app.buttons[key].waitForExistence(timeout: 3), "expected “\(key)”")
        app.buttons[key].click()
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 3), "expected “\(text)”")
    }
}
