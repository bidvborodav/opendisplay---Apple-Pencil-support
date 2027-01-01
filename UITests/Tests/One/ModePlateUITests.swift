import XCTest

/// Page 0 and the mode plate with sample values.
final class ModePlateUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var window: XCUIElement { app.windows["OpenDisplay"] }
    private var plate: XCUIElement { window.groups["app mode"] }
    private var transmitter: XCUIElement { plate.buttons["transmitter"] }
    private var receiver: XCUIElement { plate.buttons["receiver"] }

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    func testChoosesOnPageZero() {
        open("mode")
        expect("choose one on each mac. you can change it later.")
        shot(app, "page 0")
        XCTAssertFalse(window.groups["pages"].exists, "page 0 has no tabs")
        window.buttons["receiver, this is the spare mac. it becomes a screen."].click()
        expect("this mac is the receiver.")
    }

    func testAnOldMacCanOnlyReceive() {
        open("mode-receive-only")
        XCTAssertFalse(window.buttons["transmitter, needs macOS 14 or later."].isEnabled)
        window.buttons["receiver, this is the spare mac. it becomes a screen."].click()
        expect("this mac is the receiver.")
        receiver.click()
        let struck = plate.buttons["transmitter, needs macOS 14 or later"]
        XCTAssertTrue(struck.appears(within: 3))
        XCTAssertFalse(struck.isEnabled)
    }

    func testUnfoldsAndSwitches() {
        open("mode-transmitter")
        XCTAssertTrue(transmitter.appears(within: 3))
        XCTAssertFalse(receiver.exists, "folded, it has one mode")
        transmitter.click()
        XCTAssertTrue(receiver.appears(within: 3))
        shot(app, "plate, open")
        receiver.click()
        expect("this mac is the receiver.")
        XCTAssertTrue(transmitter.disappears(within: 3), "it folds")
    }

    func testFoldsWithoutSwitching() {
        open("mode-transmitter")
        unfold()
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(receiver.disappears(within: 3), "Escape folds it")
        unfold()
        transmitter.click()
        XCTAssertTrue(receiver.disappears(within: 3), "the active mode folds it")
        unfold()
        window.buttons["outside"].click()
        XCTAssertTrue(receiver.disappears(within: 3), "a press outside folds it")
        expect("pressed 1")
        expect("this mac is the transmitter.")
    }

    func testKeyboardUnfoldsAndChooses() throws {
        let setting = CFPreferencesCopyAppValue("AppleKeyboardUIMode" as CFString, kCFPreferencesAnyApplication) as? Int
        try XCTSkipUnless((setting ?? 0) & 2 != 0, "turn on System Settings > Keyboard > Keyboard navigation")
        open("mode-transmitter")
        XCTAssertTrue(transmitter.appears(within: 3))
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(receiver.appears(within: 3))
        shot(app, "plate, focus on the active mode")
        app.typeKey(.tab, modifierFlags: [])
        shot(app, "plate, focus on the other mode")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(receiver.disappears(within: 3))
        // The focus went back to the active mode.
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(receiver.appears(within: 3))
        app.typeKey(.tab, modifierFlags: [])
        app.typeKey(.space, modifierFlags: [])
        expect("this mac is the receiver.")
    }

    func testAsksWhileAPictureRuns() {
        open("mode-busy")
        unfold()
        receiver.click()
        let question = app.staticTexts["read this first switching to receiver ends every picture this mac sends. your windows move back here."]
        XCTAssertTrue(question.appears(within: 3))
        shot(app, "plate, asking")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(question.disappears(within: 3), "Escape stays")
        expect("this mac is the transmitter.")
        unfold()
        receiver.click()
        window.buttons["end and switch"].click()
        expect("this mac is the receiver.")
    }

    /// Space would press nothing if the focus were lost with the question.
    func testThePlateGetsTheFocusBack() {
        open("mode-busy")
        unfold()
        receiver.click()
        XCTAssertTrue(window.buttons["stay"].appears(within: 3))
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(window.buttons["stay"].disappears(within: 3))
        XCTAssertFalse(receiver.exists)
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(receiver.appears(within: 3))
    }

    func testModeInLightAndDark() {
        open("mode-transmitter-open")
        inLightAndDark { appearance, _ in shot(app, "plate, \(appearance)") }
    }

    private func unfold() {
        XCTAssertTrue(transmitter.appears(within: 3))
        transmitter.click()
        XCTAssertTrue(receiver.appears(within: 3))
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-view", view]
        app.launch()
        XCTAssertTrue(window.appears(within: 10))
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].appears(within: 3), "expected “\(text)”")
    }
}
