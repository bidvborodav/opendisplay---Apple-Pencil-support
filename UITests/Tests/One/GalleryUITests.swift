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

    /// The open window follows the system, both ways.
    func testLightAndDark() {
        // XCUITest switches the whole Mac and waits for every open app. One that
        // answers late, such as a mail app, says nothing about this one.
        let otherApps = XCTExpectedFailure.Options()
        otherApps.isStrict = false
        otherApps.issueMatcher = {
            $0.compactDescription.contains("Unable to update application state promptly")
                && !$0.compactDescription.contains("com.peetzweg.opensidecar")
        }
        XCTExpectFailure("another app was slow to change appearance", options: otherApps)
        let before = XCUIDevice.shared.appearance
        addTeardownBlock { XCUIDevice.shared.appearance = before }
        for (appearance, name, isRight) in [
            (.light, "light", { $0 > 0.95 }), (.dark, "dark", { $0 < 0.15 }), (.light, "light again", { $0 > 0.95 }),
        ] as [(XCUIDevice.Appearance, String, (CGFloat) -> Bool)] {
            XCUIDevice.shared.appearance = appearance
            let follows = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in isRight(self.pageBrightness()) }, object: nil)
            let result = XCTWaiter().wait(for: [follows], timeout: 5)
            shot(name)
            XCTAssertEqual(result, .completed, "the page is not \(name)")
        }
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

    /// Of the bare page, right of the sentence under the head.
    private func pageBrightness() -> CGFloat {
        let window = app.windows["OpenDisplay"]
        let sentence = app.staticTexts["Spare Mac is listening. press connect."].frame
        guard let image = NSBitmapImageRep(data: window.screenshot().pngRepresentation) else { return -1 }
        let scale = CGFloat(image.pixelsWide) / window.frame.width
        let x = (window.frame.width - 30) * scale, y = (sentence.midY - window.frame.minY) * scale
        return image.colorAt(x: Int(x), y: Int(y))?.usingColorSpace(.sRGB)?.brightnessComponent ?? -1
    }

    private func shot(_ name: String) {
        let picture = XCTAttachment(screenshot: app.windows["OpenDisplay"].screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
