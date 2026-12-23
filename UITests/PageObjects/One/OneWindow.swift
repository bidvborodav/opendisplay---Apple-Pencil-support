import AppKit
import XCTest

/// The one app's window: the mode switcher above the current mode's screen.
final class OneWindow: Screen {
    static let bundleID = "com.peetzweg.opensidecar.mac.one.uitest"

    private var window: XCUIElement { app.windows["OpenDisplay"] }
    private var question: XCUIElement { window.staticTexts["which mac is this?"] }
    private var stayButton: XCUIElement { window.buttons["stay"] }

    private static var running: [NSRunningApplication] {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
    }

    @discardableResult
    func verifyFirstRun() -> Self {
        require(question)
        return self
    }

    @discardableResult
    func verifyTransmitter() -> Self {
        require(window.radioButtons["Extend"])
        require(window.staticTexts["Show app in"])
        XCTAssertFalse(window.buttons["transmitter"].isEnabled)
        return self
    }

    @discardableResult
    func verifyReceiver() -> Self {
        require(window.staticTexts["OpenDisplay Receiver"])
        require(window.staticTexts["Waiting for a Mac to connect"])
        XCTAssertFalse(window.buttons["receiver"].isEnabled)
        return self
    }

    /// Changing mode relaunches: exactly one process is left, and it is new.
    func change(to mode: String) -> OneWindow {
        let old = Self.running.map(\.processIdentifier)
        require(window.buttons[mode]).click()
        let relaunched = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let now = Self.running.map(\.processIdentifier)
            return now.count == 1 && !old.contains(now[0])
        }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [relaunched], timeout: 15), .completed,
                       "the old process did not quit, or no new one started")
        return OneWindow(XCUIApplication(bundleIdentifier: Self.bundleID))
    }

    /// While a device is connected, a change asks; "stay" changes nothing.
    func askThenStay(changingTo mode: String) -> Self {
        let old = Self.running.map(\.processIdentifier)
        require(window.buttons[mode]).click()
        require(window.buttons["end and switch"])
        require(stayButton).click()
        XCTAssertTrue(stayButton.waitForNonExistence(timeout: 5), "still asking after stay")
        XCTAssertEqual(Self.running.map(\.processIdentifier), old, "stay relaunched the app")
        return self
    }
}
