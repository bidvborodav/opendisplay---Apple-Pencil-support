import XCTest

/// The new interface's controls, by keyboard and by their spoken names.
final class GalleryUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-appMode", "none", "-ui", "v2"]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
    }

    override func tearDown() { app.terminate() }

    /// The notice asks a question, so it has the focus from the start.
    func testEscapeCancelsTheNotice() {
        app.typeKey(.escape, modifierFlags: [])
        expect("pressed: cancelled, row 1")
    }

    func testKeyboardAlone() throws {
        // Without this setting Tab skips buttons in every Mac app. An app cannot override it.
        let mode = CFPreferencesCopyAppValue("AppleKeyboardUIMode" as CFString, kCFPreferencesAnyApplication) as? Int
        try XCTSkipUnless((mode ?? 0) & 2 != 0, "turn on System Settings > Keyboard > Keyboard navigation")
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.space, modifierFlags: [])
        expect("pressed: cancel, row 1")
        shot("focus on a key")

        // Shut down, connect, then the mode group in row 2.
        for _ in 0..<3 { app.typeKey(.tab, modifierFlags: []) }
        expect("pressed: cancel, row 2")
        app.typeKey(.rightArrow, modifierFlags: [])
        XCTAssertTrue(app.buttons["extend"].isSelected, "an arrow alone must not choose")
        shot("focus in a group")
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(app.buttons["mirror"].isSelected)
    }

    func testSpokenNames() {
        XCTAssertTrue(app.buttons["1 connect"].isSelected)
        XCTAssertTrue(app.staticTexts["check device"].exists, "the code is not spoken")
        XCTAssertTrue(app.buttons["quality"].exists, "a callout is named after its row")
        XCTAssertFalse(app.buttons["arrange displays…"].isEnabled)
        let toggle = app.checkBoxes["shared mouse and keyboard"]
        XCTAssertEqual(toggle.value as? Int, 1)
        toggle.click()
        XCTAssertEqual(toggle.value as? Int, 0)
        app.buttons["mirror"].click()
        XCTAssertTrue(app.buttons["mirror"].isSelected)
        XCTAssertFalse(app.buttons["extend"].isSelected)
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 3), "expected “\(text)”")
    }

    private func shot(_ name: String) {
        let picture = XCTAttachment(screenshot: app.windows["OpenDisplay"].screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
