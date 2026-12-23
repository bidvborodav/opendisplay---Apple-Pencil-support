import AppKit
import XCTest

/// The one app's window: the mode switcher above the current mode's screen.
final class OneWindow: Screen {
    private static let bundleID = "com.peetzweg.opensidecar.mac.one.uitest"
    /// The build under test, next to the test runner. A path, because a bundle
    /// ID does not say which copy is meant.
    static let url = Bundle.main.bundleURL.deletingLastPathComponent()
        .appendingPathComponent("OpenDisplay One UITest.app")
    /// The same build in another folder, put there by the test target.
    private static let secondURL = Bundle.main.bundleURL.deletingLastPathComponent()
        .appendingPathComponent("SecondCopy/OpenDisplay One UITest.app")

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

    /// The device list starts at the window's lower edge, where a click misses.
    func connectManual(_ endpoint: String) -> Self {
        window.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -290)
        _ = SenderWindow(app).connectManual(endpoint)
        return self
    }

    /// Changing mode relaunches: exactly one process is left, and it is new.
    func change(to mode: String) -> OneWindow {
        let old = Self.running.map(\.processIdentifier)
        require(window.buttons[mode]).click()
        // An iPhone or iPad on this Mac's usb connects by itself, and then the app asks first.
        let end = window.buttons["end and switch"]
        if end.waitForExistence(timeout: 1) { end.click() }
        let relaunched = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let now = Self.running.map(\.processIdentifier)
            return now.count == 1 && !old.contains(now[0])
        }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [relaunched], timeout: 15), .completed,
                       "the old process did not quit, or no new one started")
        return OneWindow(XCUIApplication(url: Self.url))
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

    /// Opening a copy from another folder shows the running one and quits.
    func openSecondCopy() -> Self {
        let first = Self.running
        XCTAssertEqual(first.count, 1)
        window.buttons[XCUIIdentifierCloseWindow].click()
        XCTAssertTrue(window.waitForNonExistence(timeout: 5), "the window did not close")

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        configuration.arguments = SenderWindow.testArguments
        let opened = XCTestExpectation(description: "second copy opened")
        NSWorkspace.shared.openApplication(at: Self.secondURL, configuration: configuration) { app, _ in
            if app != nil { opened.fulfill() }
        }
        XCTAssertEqual(XCTWaiter().wait(for: [opened], timeout: 10), .completed, "the second copy did not start")

        require(window)
        let alone = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            Self.running.map(\.processIdentifier) == first.map(\.processIdentifier)
        }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [alone], timeout: 10), .completed, "two copies are running")
        return self
    }
}
