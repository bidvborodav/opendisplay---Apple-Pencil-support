import Carbon.HIToolbox
import XCTest

/// The receiver's two pages with sample values.
final class ReceiverUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var keys: XCUIElementQuery { app.windows["OpenDisplay"].buttons }
    private var shared: XCUIElement { app.checkBoxes["control this mac"] }
    /// Too long to search for as a whole.
    private var question: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@ OR value BEGINSWITH %@", "turn off control?", "turn off control?")).firstMatch
    }

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    /// Typing Latin text times out while the Mac has another layout selected, such as Ukrainian.
    private func withLatinKeyboard(_ type: () -> Void) {
        let before = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        TISSelectInputSource(TISCopyCurrentASCIICapableKeyboardInputSource().takeRetainedValue())
        defer { TISSelectInputSource(before) }
        type()
    }

    func testReceive() {
        open("receive-hidden")
        press("this mac, window closed. show the window")
        expect("showed window")
        XCTAssertFalse(keys["full screen"].exists, "the press only shows the window")
        sleep(1)
        press("this mac, receiving. show its options")
        expect("3024 × 1900 at 60 fps")
        press("full screen")
        expect("went full screen")
        let name = app.textFields["name"]
        XCTAssertEqual(name.value as? String, "Spare Mac")
        name.click()
        withLatinKeyboard {
            app.typeKey("a", modifierFlags: .command)
            app.typeText("Kitchen 2")
        }
        XCTAssertEqual(name.value as? String, "Kitchen 2", "a digit is text here")
        shot(app, "receive, name")
        app.typeKey("2", modifierFlags: .command)
        expect("the other mac removes this display.")
        app.typeKey("1", modifierFlags: [])
        XCTAssertTrue(keys["this mac, receiving. show its options"].appears(within: 3))
        XCTAssertFalse(name.exists, "another page folds the options away")
    }

    func testWaitingSaysItsName() {
        open("receive-waiting")
        expect("this mac is called Spare Mac. press it on the other mac.")
        XCTAssertFalse(keys["the other mac"].isEnabled, "nobody is there yet")
        press("this mac, waiting. show its options")
        XCTAssertTrue(keys["full screen"].appears(within: 3))
        XCTAssertFalse(keys["full screen"].isEnabled, "no picture yet")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(keys["full screen"].disappears(within: 3))
    }

    func testUpdateNamesTheOldMac() {
        open("receive-update")
        press("update OpenDisplay on this mac.")
        press("check for updates…")
        expect("checked")
        app.terminate()
        open("receive-old-other")
        expect("update OpenDisplay on the other mac.")
        press("this mac, update needed. show its options")
        XCTAssertTrue(keys["full screen"].appears(within: 3))
        XCTAssertFalse(keys["check for updates…"].exists)
    }

    func testTurningOnAsksForThePermission() {
        open("share-off")
        expect("lets its mouse and keyboard work here.")
        shared.click()
        press("open settings…, accessibility")
        expect("pressed open settings…")
        XCTAssertTrue(app.staticTexts["control option command escape"].appears(within: 3))
        shared.click()
        expect("lets its mouse and keyboard work here.")
    }

    func testTurningOffInUseAlwaysAsks() {
        open("share-in-use")
        expect("its mouse and keyboard are working here.")
        shared.click()
        XCTAssertTrue(question.appears(within: 3))
        shot(app, "control, asking")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(question.disappears(within: 3), "Escape keeps it on")
        XCTAssertTrue(shared.exists, "and the options stay open")
        expect("take mouse and keyboard back")
        shared.click()
        press("turn off")
        expect("lets its mouse and keyboard work here.")
        XCTAssertEqual(shared.value as? Int, 0)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(shared.disappears(within: 3))
    }

    /// Space would press nothing if the focus were lost with the question.
    func testTheSwitchGetsTheFocusBack() {
        open("share-in-use")
        shared.click()
        XCTAssertTrue(question.appears(within: 3))
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(question.disappears(within: 3))
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(question.appears(within: 3))
    }

    func testTheQuestionGoesWithThePointer() {
        open("share-asking-leaves")
        XCTAssertTrue(question.appears(within: 3))
        XCTAssertTrue(question.disappears(within: 8))
        expect("take mouse and keyboard back")
    }

    func testWifiKeepsItOff() {
        open("share-wifi")
        expect("connect a cable to use this.")
        XCTAssertFalse(shared.isEnabled)
        XCTAssertTrue(app.staticTexts["right: one cable, mac to mac"].exists)
        press("2 app")
        expect("the other mac removes this display.")
    }

    func testReceiverPagesInLightAndDark() {
        open("share-on")
        inLightAndDark { appearance, _ in shot(app, "control, \(appearance)") }
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-view", view]
        app.launch()
        XCTAssertTrue(app.windows["OpenDisplay"].appears(within: 10))
    }

    private func press(_ key: String) {
        XCTAssertTrue(keys[key].appears(within: 3), "expected “\(key)”")
        keys[key].click()
    }

    private func expect(_ text: String) {
        XCTAssertTrue(app.staticTexts[text].appears(within: 3), "expected “\(text)”")
    }
}
