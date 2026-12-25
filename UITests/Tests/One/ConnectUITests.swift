import XCTest

/// Page 1 with sample devices: Tablet failed, Spare Mac is a screen, Studio iPad is ready.
final class ConnectUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)

    override func setUp() {
        continueAfterFailure = false
        open("connect")
    }

    override func tearDown() { app.terminate() }

    func testFailedDeviceCanBeLetGo() {
        XCTAssertTrue(app.staticTexts["1 of 3 connected"].exists)
        app.buttons["get the app"].click()
        expect("scan this with the Android device to get OpenDisplay. it can only be a screen for this mac.")
        app.buttons["back to page 1"].click()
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
        // Tablet, then Spare Mac.
        for _ in 0..<2 { app.typeKey(.tab, modifierFlags: []) }
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(disconnect.waitForExistence(timeout: 3))
        shot(app, "focus on a device")
        // Studio iPad, then the card: no stop without a ring between them.
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(app.buttons["Spare Mac, ready. connect"].waitForExistence(timeout: 3), "the next stop is disconnect")
    }

    func testAMissingPermissionStandsUnderThisMac() {
        open("connect-3-denied")
        expect("screen recording is off. press Spare Mac to turn it on.")
        XCTAssertTrue(app.staticTexts["this mac, needs permission"].exists)
        app.buttons["Spare Mac, ready. turn on screen recording"].click()
        expect("pressed Spare Mac")

        open("connect-1-reopen")
        expect("allowed. Spare Mac connects after this.")
        XCTAssertTrue(app.staticTexts["this mac, reopen needed"].exists)
        XCTAssertTrue(app.buttons["Spare Mac, ready. reopen OpenDisplay"].exists)
        app.buttons["reopen"].click()
        expect("pressed Spare Mac")
    }

    func testControlsOfAnotherDeviceOpenAndClose() {
        let ipad = app.buttons["controls, how to use this mac from the iPad."]
        app.buttons["Studio iPad, ready. connect"].click()
        let extending = app.buttons["Studio iPad, extending. show its controls"]
        XCTAssertTrue(extending.waitForExistence(timeout: 5))
        extending.click()
        XCTAssertTrue(ipad.waitForExistence(timeout: 3), "a card of a device with touch explains it")
        XCTAssertEqual(ipad.value as? String, "collapsed")
        ipad.click()
        expect("Slide one finger to drag, for example to move a window or select text.")
        XCTAssertEqual(ipad.value as? String, "expanded")
        expect("shake the iPad for its settings.")
        sleep(1)
        XCTAssertTrue(app.staticTexts["shake the iPad for its settings."].isHittable, "scrolled into sight")
        shot(app, "controls in a card")
        app.buttons["Spare Mac, extending. show its controls"].click()
        XCTAssertTrue(ipad.waitForNonExistence(timeout: 3), "a mac has no touch controls")
    }

    func testOtherDevicesPage() {
        app.buttons["get the app"].click()
        let android = app.buttons["controls, how to use this mac from the Android device."]
        XCTAssertTrue(android.waitForExistence(timeout: 3), "opens at the device without the app")
        android.click()
        expect("a pen draws with pressure and tilt.")
        toTop()
        app.buttons["iphone"].click()
        let iphone = app.buttons["controls, how to use this mac from the iPhone."]
        XCTAssertTrue(iphone.waitForExistence(timeout: 3))
        XCTAssertEqual(iphone.value as? String, "expanded", "stays open for another device")
        sleep(1)
        shot(app, "other devices")
        iphone.click()
        XCTAssertTrue(app.staticTexts["Slide two fingers to scroll."].waitForNonExistence(timeout: 3))
        toTop()
        app.buttons["pc"].click()
        XCTAssertTrue(iphone.waitForNonExistence(timeout: 3), "a pc has no touch controls")

        let board = NSPasteboard.general, before = board.string(forType: .string)
        app.buttons["copy link"].click()
        XCTAssertTrue(app.buttons["copied"].waitForExistence(timeout: 3))
        XCTAssertEqual(board.string(forType: .string), "https://opendisplay.app/docs/")
        board.clearContents()
        if let before { board.setString(before, forType: .string) }
        app.buttons["back to page 1"].click()
        XCTAssertTrue(app.staticTexts["1 of 3 connected"].waitForExistence(timeout: 3))
    }

    func testConnectPageInLightAndDark() {
        inLightAndDark { appearance, _ in shot(app, "connect, \(appearance)") }
    }

    /// A key that scrolled away lies under the strip, and a click would land there.
    private func toTop() { app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: 600) }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 3), "expected “\(text)”")
    }
}
