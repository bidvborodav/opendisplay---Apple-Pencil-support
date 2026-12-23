import XCTest

/// Page 2 with sample settings.
final class PictureUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var keys: XCUIElementQuery { app.windows["OpenDisplay"].buttons }
    /// The numbers in the figure have the names of their rows.
    private var modeNumber: XCUIElement { keys["mode"] }
    private var qualityNumber: XCUIElement { keys["quality"] }

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    func testChoicesAndNumbers() {
        open("picture")
        expect("each screen adds space.")
        XCTAssertTrue(app.images["this mac on the left, a screen on the right."].exists)
        qualityNumber.click()
        XCTAssertTrue(qualityNumber.isSelected)
        XCTAssertFalse(modeNumber.isSelected)

        keys["mirror"].click()
        expect("each screen copies this one.")
        XCTAssertTrue(keys["mirror"].isSelected)
        XCTAssertFalse(keys["extend"].isSelected)
        XCTAssertTrue(modeNumber.isSelected, "the pointer in a row lights its number")

        keys["balanced"].click()
        expect("sends fewer pixels, so motion is smoother.")
        keys["fast"].click()
        expect("sends the fewest pixels. use it when wifi stutters.")
        XCTAssertTrue(qualityNumber.isSelected)
        XCTAssertFalse(modeNumber.isSelected)
        shot(app, "picture, mirror and fast")

        keys["arrange displays…"].click()
        expect("opened displays")
    }

    func testTwoScreensAreWarned() {
        open("picture-two")
        let warning = app.staticTexts.matching(NSPredicate(format: "value == %@ OR label == %@",
                                                           "changes every screen. each one restarts.",
                                                           "changes every screen. each one restarts."))
        XCTAssertTrue(warning.firstMatch.waitForExistence(timeout: 3))
        XCTAssertEqual(warning.count, 2)
    }

    func testKeyboard() throws {
        let setting = CFPreferencesCopyAppValue("AppleKeyboardUIMode" as CFString, kCFPreferencesAnyApplication) as? Int
        try XCTSkipUnless((setting ?? 0) & 2 != 0, "turn on System Settings > Keyboard > Keyboard navigation")
        open("picture")
        // The two mode buttons of the app, the two numbers, then "extend".
        for _ in 0..<5 { app.typeKey(.tab, modifierFlags: []) }
        XCTAssertTrue(modeNumber.isSelected, "the focus in a row lights its number")
        app.typeKey(.rightArrow, modifierFlags: [])
        XCTAssertTrue(keys["extend"].isSelected, "an arrow only moves the focus")
        shot(app, "focus on mirror")
        app.typeKey(.space, modifierFlags: [])
        expect("each screen copies this one.")
        app.typeKey(.tab, modifierFlags: [])
        XCTAssertTrue(qualityNumber.waitForSelected(), "the next stop is quality")
    }

    func testPicturePageInLightAndDark() {
        open("picture")
        inLightAndDark { appearance, _ in shot(app, "picture, \(appearance)") }
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-ui", "v2", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 3), "expected “\(text)”")
    }
}

private extension XCUIElement {
    func waitForSelected() -> Bool {
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: self)
        return XCTWaiter().wait(for: [selected], timeout: 3) == .completed
    }
}
