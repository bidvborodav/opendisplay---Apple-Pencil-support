import Carbon.HIToolbox
import XCTest

/// The receiver's three pages with sample values.
final class ReceiverUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var keys: XCUIElementQuery { app.windows["OpenDisplay"].buttons }
    private var shared: XCUIElement { app.checkBoxes["control from the other mac"] }
    /// Too long to search for as a whole.
    private var question: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH %@", "you are using the other mac's mouse and keyboard.")).firstMatch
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
        expect("the picture still arrives. press show window to see it.")
        press("show window")
        expect("3024 × 1900 at 60 fps")
        XCTAssertFalse(app.staticTexts["the picture still arrives. press show window to see it."].exists)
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
        app.typeKey("3", modifierFlags: .command)
        expect("the other mac removes this display.")
        app.typeKey("1", modifierFlags: [])
        XCTAssertTrue(name.appears(within: 3))
        XCTAssertFalse(app.staticTexts["performance overlay"].exists, "a debug feature")
    }

    func testNoControlMovesWithTheState() {
        open("receive-waiting")
        XCTAssertTrue(keys["full screen"].appears(within: 3))
        XCTAssertFalse(keys["full screen"].isEnabled, "no picture yet")
        let waiting = keys["full screen"].frame, name = app.textFields["name"].frame, window = app.windows["OpenDisplay"].frame
        app.terminate()
        open("receive-receiving")
        XCTAssertTrue(keys["full screen"].appears(within: 3))
        XCTAssertTrue(keys["full screen"].isEnabled)
        let moved = app.windows["OpenDisplay"].frame
        XCTAssertEqual(keys["full screen"].frame.minY - moved.minY, waiting.minY - window.minY, accuracy: 1)
        XCTAssertEqual(app.textFields["name"].frame.minY - moved.minY, name.minY - window.minY, accuracy: 1)
    }

    func testUpdateNamesTheOldMac() {
        open("receive-update")
        press("check for updates…")
        expect("checked")
        app.terminate()
        open("receive-old-other")
        expect("update OpenDisplay on Studio Mac.")
        XCTAssertFalse(keys["check for updates…"].exists)
    }

    func testTurningOnAsksForThePermission() {
        open("share-off")
        XCTAssertTrue(app.staticTexts["right: one cable, mac to mac"].appears(within: 3))
        shared.click()
        press("open settings…, accessibility")
        expect("pressed open settings…")
        XCTAssertTrue(app.staticTexts["control option command escape"].appears(within: 3))
        shared.click()
        XCTAssertTrue(app.staticTexts["right: one cable, mac to mac"].appears(within: 3), "off at once: nobody uses it")
    }

    func testTurningOffInUseAlwaysAsks() {
        open("share-in-use")
        expect("the other mac's mouse and keyboard are working here.")
        shared.click()
        XCTAssertTrue(question.appears(within: 3))
        shot(app, "control, asking")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(question.disappears(within: 3), "Escape keeps it on")
        expect("take them back")
        shared.click()
        press("turn off")
        XCTAssertTrue(app.staticTexts["right: one cable, mac to mac"].appears(within: 3))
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
        expect("take them back")
    }

    func testWifiKeepsItOff() {
        open("share-wifi")
        expect("connect a cable first. it stays off on wifi.")
        XCTAssertFalse(shared.isEnabled)
        press("3 app")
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
