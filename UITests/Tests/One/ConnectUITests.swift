import XCTest

/// Page 1 with sample devices: Tablet failed, Spare Mac is a screen, Studio iPad is ready.
final class ConnectUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-appMode", "none", "-ui", "v2", "-view", "connect"]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
    }

    override func tearDown() { app.terminate() }

    func testFailedDeviceCanBeLetGo() {
        XCTAssertTrue(app.staticTexts["1 of 3 connected"].exists)
        app.buttons["get the app"].click()
        expect("scan this with the Android device to get OpenDisplay. it can only be a screen for this mac.")
        app.buttons["back"].click()
        app.buttons["dismiss Tablet"].click()
        expect("it will not connect by itself until you press it.")
        expect("Tablet is near. press it to connect.")
        XCTAssertFalse(app.buttons["dismiss Tablet"].exists)

        app.buttons["Tablet, ready. connect"].click()
        XCTAssertTrue(app.buttons["Tablet, extending. show its controls"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 of 3 connected"].exists)
        expect("Studio iPad is near. press it to connect.")
        XCTAssertFalse(app.staticTexts["it will not connect by itself until you press it."].exists)
    }

    func testCardOpensResizesAndCloses() {
        let mac = app.buttons["Spare Mac, extending. show its controls"], disconnect = app.buttons["disconnect"]
        mac.click()
        XCTAssertTrue(disconnect.waitForExistence(timeout: 3))
        XCTAssertTrue(mac.isSelected)
        expect("extending, on the cable")
        app.buttons["more space"].click()
        expect("looks like 1890 × 1188")
        shot(app, "card")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(disconnect.waitForNonExistence(timeout: 3), "Escape closes the card")
        mac.click()
        XCTAssertTrue(disconnect.waitForExistence(timeout: 3))
        mac.click()
        XCTAssertTrue(disconnect.waitForNonExistence(timeout: 3), "a second press closes the card")
        mac.click()
        disconnect.click()
        XCTAssertTrue(app.buttons["Spare Mac, ready. connect"].waitForExistence(timeout: 3))
        XCTAssertFalse(disconnect.exists)
    }

    func testKeyboardReachesTheDevices() throws {
        let mode = CFPreferencesCopyAppValue("AppleKeyboardUIMode" as CFString, kCFPreferencesAnyApplication) as? Int
        try XCTSkipUnless((mode ?? 0) & 2 != 0, "turn on System Settings > Keyboard > Keyboard navigation")
        let disconnect = app.buttons["disconnect"]
        // The two mode buttons, Tablet, then Spare Mac.
        for _ in 0..<4 { app.typeKey(.tab, modifierFlags: []) }
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(disconnect.waitForExistence(timeout: 3))
        shot(app, "focus on a device")
        // Studio iPad, then the card: no stop without a ring between them.
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(app.buttons["Spare Mac, ready. connect"].waitForExistence(timeout: 3), "the next stop is disconnect")
    }

    func testConnectPageInLightAndDark() {
        inLightAndDark { appearance, _ in shot(app, "connect, \(appearance)") }
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 3), "expected “\(text)”")
    }
}
