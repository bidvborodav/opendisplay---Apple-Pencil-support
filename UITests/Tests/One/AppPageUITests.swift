import XCTest

/// Page 4 with sample devices.
final class AppPageUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var keys: XCUIElementQuery { app.windows["OpenDisplay"].buttons }
    private let warning = "this shuts down Old iMac now. an app with unsaved changes can still stop it."

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    func testShutDownAlwaysAsksAndNamesTheMac() {
        open("app-two-macs")
        press("shut down Old iMac")
        expect(warning)
        XCTAssertFalse(app.staticTexts["shut down mac"].exists)
        XCTAssertFalse(app.staticTexts["shut down imac"].exists, "one press only asks")
        XCTAssertFalse(keys["shut down Spare Mac"].exists, "only the mac in question")
        shot(app, "app, asking")

        press("cancel")
        XCTAssertTrue(app.staticTexts[warning].waitForNonExistence(timeout: 3))
        press("shut down Old iMac")
        expect(warning)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(app.staticTexts[warning].waitForNonExistence(timeout: 3), "Escape means cancel")

        press("shut down Old iMac")
        expect(warning)
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(app.staticTexts[warning].exists, "Return does not shut down")
        press("shut down Old iMac")
        expect("shut down imac")
        XCTAssertTrue(keys["shut down Spare Mac"].waitForExistence(timeout: 3))
        XCTAssertFalse(keys["shut down Old iMac"].exists)
        XCTAssertFalse(keys["disconnect all"].exists, "one picture is left")
    }

    /// Space would press nothing if the focus were lost with the question.
    func testTheKeyThatAskedGetsTheFocusBack() {
        open("app-two-macs")
        press("shut down Old iMac")
        expect(warning)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(app.staticTexts[warning].waitForNonExistence(timeout: 3))
        app.typeKey(.space, modifierFlags: [])
        expect(warning)
    }

    func testTheQuestionGoesWithItsMac() {
        open("app-asking-leaves")
        let question = app.staticTexts["this shuts down Spare Mac now. an app with unsaved changes can still stop it."]
        XCTAssertTrue(question.waitForExistence(timeout: 3))
        XCTAssertTrue(question.waitForNonExistence(timeout: 8))
    }

    func testRows() {
        open("app-two")
        expect("ends 2 pictures.")
        let hint = app.staticTexts["open OpenDisplay again to see this sheet."]
        XCTAssertFalse(hint.exists)
        press("background")
        XCTAssertTrue(hint.waitForExistence(timeout: 3))
        XCTAssertTrue(keys["background"].isSelected)
        press("dock")
        XCTAssertTrue(hint.waitForNonExistence(timeout: 3))
        press("show logs in Finder"); expect("showed logs")
        press("check for updates…"); expect("checked")
        press("quit"); expect("pressed quit")
        press("disconnect all"); expect("disconnected all")
        XCTAssertFalse(keys["shut down Spare Mac"].exists)
    }

    func testAppPageInLightAndDark() {
        open("app-asking-two")
        inLightAndDark { appearance, _ in shot(app, "app, \(appearance)") }
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
    }

    private func press(_ key: String) {
        XCTAssertTrue(keys[key].waitForExistence(timeout: 3), "expected “\(key)”")
        keys[key].click()
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 3), "expected “\(text)”")
    }
}
