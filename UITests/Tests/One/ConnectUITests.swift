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
        let strip = app.buttons["Tablet did not connect. press here to fix it."]
        strip.click()
        expect("OpenDisplay did not open. install it on Tablet. if Tablet asks about a usb accessory, allow it.")
        XCTAssertFalse(app.buttons["disconnect Tablet"].exists, "it has no connection to end")
        shot(app, "options, failed")
        app.buttons["get the app"].click()
        expect("scan this with the Android device to get OpenDisplay. it can only be a screen for this mac.")
        app.buttons["back to page 1"].click()
        // A press on it only explains. It never tries again by itself.
        app.buttons["Tablet, failed. show its options"].click()
        XCTAssertTrue(app.buttons["try Tablet again"].appears(within: 3))
        app.buttons["dismiss Tablet"].click()
        XCTAssertTrue(app.buttons["Tablet, ready. connect"].appears(within: 3))
        XCTAssertFalse(strip.exists, "nothing is left to do")
        XCTAssertFalse(app.buttons["dismiss Tablet"].exists)

        sleep(1)
        app.buttons["Tablet, ready. connect"].click()
        XCTAssertTrue(app.buttons["Tablet, extending. show its options"].appears(within: 5))
        XCTAssertTrue(app.staticTexts["2 of 3 connected"].exists)
    }

    func testOptionsOpenResizeAndFold() {
        let mac = app.buttons["Spare Mac, extending. show its options"], disconnect = app.buttons["disconnect Spare Mac"]
        mac.doubleClick()
        XCTAssertTrue(disconnect.appears(within: 3))
        XCTAssertTrue(mac.isSelected, "a double click is one press")
        XCTAssertFalse(app.buttons["other devices"].exists, "the options cover it")
        app.buttons["more space"].click()
        expect("looks like 1890 × 1188")
        shot(app, "options")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(disconnect.disappears(within: 3), "Escape folds them")
        XCTAssertTrue(app.windows["OpenDisplay"].exists)
        mac.click()
        XCTAssertTrue(disconnect.appears(within: 3))
        sleep(1)
        mac.click()
        XCTAssertTrue(disconnect.disappears(within: 3), "a second press folds them")
        sleep(1)
        mac.click()
        XCTAssertTrue(disconnect.appears(within: 3))
        // Another part: the options stay up.
        app.buttons["this mac. show its options"].click()
        XCTAssertTrue(app.buttons["arrange displays…"].appears(within: 3))
        XCTAssertFalse(disconnect.exists)
        app.windows["OpenDisplay"].coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 12, dy: 300)).click()
        XCTAssertTrue(app.buttons["arrange displays…"].disappears(within: 3), "a press beside the drawing folds them")
        sleep(1)
        mac.click()
        XCTAssertTrue(disconnect.appears(within: 3))
        disconnect.clickWhenStill()
        XCTAssertTrue(app.buttons["Spare Mac, ready. connect"].appears(within: 3))
        XCTAssertFalse(disconnect.exists)
    }

    func testOptionsOfThisMac() {
        open("connect-mac")
        let size = app.buttons["more space"]
        for name in ["mirror", "fast"] {
            app.buttons[name].click()
            XCTAssertTrue(app.buttons[name].isSelected)
        }
        shot(app, "options, this mac")
        app.buttons["Spare Mac, extending. show its options"].click()
        XCTAssertTrue(app.buttons["disconnect Spare Mac"].appears(within: 3))
        XCTAssertFalse(size.exists, "a copy of this mac has no size of its own")
        open("connect-mac-ready")
        XCTAssertFalse(app.buttons["arrange displays…"].isEnabled, "no screen to arrange")
    }

    func testTheOptionsGoWithTheConnection() {
        open("connect-device-leaves")
        let disconnect = app.buttons["disconnect Spare Mac"]
        XCTAssertTrue(disconnect.appears(within: 3))
        XCTAssertTrue(disconnect.disappears(within: 8))
        XCTAssertTrue(app.buttons["Spare Mac, ready. connect"].exists)
    }

    func testTheMapTurnsBackToADeviceThatConnects() {
        open("connect-7")
        app.buttons["show 2 more devices"].click()
        let kitchen = app.buttons["Kitchen iPad, ready. connect"]
        XCTAssertTrue(kitchen.appears(within: 3))
        XCTAssertTrue(app.buttons["back to the first devices"].exists)
        kitchen.click()
        XCTAssertTrue(app.buttons["Kitchen iPad, extending. show its options"].appears(within: 5))
        XCTAssertTrue(app.buttons["show 2 more devices"].exists, "the first page")
    }

    func testKeyboardReachesTheDevices() throws {
        let mode = CFPreferencesCopyAppValue("AppleKeyboardUIMode" as CFString, kCFPreferencesAnyApplication) as? Int
        try XCTSkipUnless((mode ?? 0) & 2 != 0, "turn on System Settings > Keyboard > Keyboard navigation")
        // By place: Studio iPad, then Spare Mac.
        for _ in 0..<2 { app.typeKey(.tab, modifierFlags: []) }
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(app.buttons["disconnect Spare Mac"].appears(within: 3))
        shot(app, "focus on a device")
        // This mac, Tablet, then the options: nothing that they cover is between them.
        for _ in 0..<3 { app.typeKey(.tab, modifierFlags: []) }
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(app.buttons["Spare Mac, ready. connect"].appears(within: 3), "the next stop is disconnect")
    }

    func testAMissingPermissionStandsUnderThisMac() {
        open("connect-3-denied")
        app.buttons["Spare Mac, ready. allow screen recording"].click()
        expect("pressed Spare Mac")
        app.buttons["screen recording is off. press Spare Mac, then allow it."].click()
        XCTAssertTrue(app.buttons["this mac, needs permission. show its options"].isSelected, "the permission belongs to this mac")
        app.buttons["open settings…, screen & system audio recording"].click()
        expect("pressed open settings…")

        open("connect-1-reopen")
        expect("screen recording is allowed. reopen OpenDisplay to use it.")
        XCTAssertTrue(app.buttons["this mac, reopen needed. show its options"].exists)
        XCTAssertTrue(app.buttons["Spare Mac, ready. reopen OpenDisplay"].exists)
        app.buttons["reopen"].click()
        expect("pressed Spare Mac")
    }

    func testControlsOfAnotherDeviceOpenAndClose() {
        let ipad = app.buttons["controls, how to use this mac from the iPad."]
        app.buttons["Studio iPad, ready. connect"].click()
        let extending = app.buttons["Studio iPad, extending. show its options"]
        XCTAssertTrue(extending.appears(within: 5))
        extending.click()
        XCTAssertTrue(ipad.appears(within: 3), "the options of a device with touch explain it")
        XCTAssertEqual(ipad.value as? String, "collapsed")
        // XCUITest calls this row not hittable, and a real click opens it.
        ipad.clickCentre()
        expect("Slide one finger to drag, for example to move a window or select text.")
        XCTAssertEqual(ipad.value as? String, "expanded")
        expect("shake the iPad for its settings.")
        sleep(1)
        XCTAssertTrue(app.staticTexts["shake the iPad for its settings."].isHittable, "in sight")
        shot(app, "controls in the options")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(ipad.disappears(within: 3))
        app.buttons["Spare Mac, extending. show its options"].click()
        XCTAssertTrue(app.buttons["disconnect Spare Mac"].appears(within: 3))
        XCTAssertFalse(ipad.exists, "a mac has no touch controls")
    }

    func testTheQuestionBeforeASwitchLeavesTheMap() {
        open("connect-asking")
        let stay = app.buttons["stay"], mac = app.buttons["this mac. show its options"]
        XCTAssertTrue(stay.appears(within: 3))
        let place = mac.frame
        sleep(1)
        shot(app, "question over the map")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(stay.disappears(within: 3), "Escape stays")
        XCTAssertEqual(mac.frame, place)
    }

    func testOtherDevicesPage() {
        // The sentence speaks about the Tablet, so it opens there.
        app.buttons["other devices"].click()
        let android = app.buttons["controls, how to use this mac from the Android device."]
        XCTAssertTrue(android.appears(within: 3), "opens at the device without the app")
        android.click()
        expect("a pen draws with pressure and tilt.")
        toTop()
        app.buttons["iphone"].click()
        let iphone = app.buttons["controls, how to use this mac from the iPhone."]
        XCTAssertTrue(iphone.appears(within: 3))
        XCTAssertEqual(iphone.value as? String, "expanded", "stays open for another device")
        sleep(1)
        shot(app, "other devices")
        iphone.click()
        XCTAssertTrue(app.staticTexts["Slide two fingers to scroll."].disappears(within: 3))
        toTop()
        app.buttons["pc"].click()
        XCTAssertTrue(iphone.disappears(within: 3), "a pc has no touch controls")

        let board = NSPasteboard.general, before = board.string(forType: .string)
        app.buttons["copy link"].click()
        XCTAssertTrue(app.buttons["copied"].appears(within: 3))
        XCTAssertEqual(board.string(forType: .string), "https://opendisplay.app/docs/")
        board.clearContents()
        if let before { board.setString(before, forType: .string) }
        app.buttons["back to page 1"].click()
        XCTAssertTrue(app.staticTexts["1 of 3 connected"].appears(within: 3))
    }

    func testConnectPageInLightAndDark() {
        inLightAndDark { appearance, _ in shot(app, "connect, \(appearance)") }
    }

    /// A key that scrolled away lies under the strip, and a click would land there.
    private func toTop() { app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: 600) }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].appears(within: 10))
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].appears(within: 3), "expected “\(text)”")
    }
}
