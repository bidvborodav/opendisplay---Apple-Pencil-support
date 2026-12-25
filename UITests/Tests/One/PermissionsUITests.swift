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
        press("open settings…, screen & system audio recording")
        expect("pressed open settings…")
        XCTAssertTrue(app.staticTexts["screen & system audio recording, allowed"].exists)
        XCTAssertTrue(warning.appears(within: 3))
        shot(app, "permissions, steps")
        press("open settings…, system & app protection override")
        expect("pressed open settings…")
        XCTAssertTrue(warning.disappears(within: 3))
        XCTAssertTrue(app.buttons["open settings…, local network"].exists, "unknown keeps its key")
    }

    func testOffAndReopen() {
        open("permissions-26-off")
        XCTAssertTrue(app.staticTexts["screen & system audio recording, off"].appears(within: 3))
        XCTAssertFalse(app.buttons["reset entry, screen & system audio recording"].exists, "it is only off")
        app.terminate()
        open("permissions-26-not-recognised")
        press("reset entry, screen & system audio recording")
        expect("pressed reset entry")
        app.terminate()
        open("permissions-26-relaunch")
        press("reopen, screen & system audio recording")
        expect("pressed reopen")
    }

    func testResetAfterAFailedTry() {
        open("permissions-27.3-tried")
        let question = app.staticTexts["still not working? reset removes the old entry, then you allow it again."]
        XCTAssertTrue(question.appears(within: 3))
        shot(app, "permissions, tried")
        // The key is below the edge of the window.
        app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -400)
        press("reset entry, system & app protection override")
        expect("pressed reset entry")
        XCTAssertTrue(question.disappears(within: 3), "a reset starts again")
        XCTAssertTrue(app.buttons["open settings…, system & app protection override"].exists)
    }

    func testPermissionsPageInLightAndDark() {
        open("permissions-27.3-next")
        inLightAndDark { appearance, _ in shot(app, "permissions, \(appearance)") }
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].appears(within: 10))
    }

    private func press(_ key: String) {
        XCTAssertTrue(app.buttons[key].appears(within: 3), "expected “\(key)”")
        app.buttons[key].click()
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].appears(within: 3), "expected “\(text)”")
    }
}
