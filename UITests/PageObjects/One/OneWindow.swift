import AppKit
import XCTest

/// The one app's window: the sheet of the current mode, or page 0.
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
    private var plate: XCUIElement { window.groups["app mode"] }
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
        require(window.buttons["1 connect"])
        require(plate.buttons["transmitter"])
        return self
    }

    @discardableResult
    func verifyReceiver() -> Self {
        require(window.buttons["1 receive"])
        require(window.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'this mac is called' OR value BEGINSWITH 'this mac is called'")).firstMatch)
        require(plate.buttons["receiver"])
        return self
    }

    /// Connect the device of the `-host`/`-port` endpoint, and no other.
    func connectManual(_ endpoint: String) throws -> Self {
        // Without the permission the press would raise the alert from macOS, or open System Settings.
        window.buttons["2 permissions"].clickCentre()
        require(window.staticTexts["permissions"])
        let key = window.buttons.matching(NSPredicate(format: "label CONTAINS 'recording'")).firstMatch
        try XCTSkipIf(key.exists, "allow screen recording for the UITest build: without it no session starts")
        window.buttons["1 connect"].clickCentre()
        let device = window.buttons["Manual (\(endpoint)), ready. connect"]
        require(device).click()
        XCTAssertTrue(device.disappears(within: 5), "it did not start to connect")
        return self
    }

    /// "other devices" opens over page 1, and the tab leads back.
    func openOtherDevicesAndReturn() -> Self {
        require(window.buttons["other devices"]).click()
        require(window.buttons["back to page 1"])
        window.buttons["1 connect"].clickCentre()
        XCTAssertTrue(window.buttons["back to page 1"].disappears(within: 5), "the tab closes it")
        return self
    }

    /// Every page of the real app opens.
    func turnPages(_ pages: [(tab: String, shows: String)]) -> Self {
        for page in pages {
            require(window.buttons[page.tab]).clickCentre()
            require(window.staticTexts[page.shows])
        }
        return self
    }

    /// Finds the switch as the last launch left it, and turns it over. Returns the new value.
    func turnSounds(on page: String, expecting old: Int? = nil) -> Int {
        require(window.buttons[page]).clickCentre()
        let sounds = require(window.checkBoxes["sounds"]), value = sounds.value as? Int
        if let old { XCTAssertEqual(value, old, "the choice was not kept") }
        sounds.click()
        XCTAssertEqual(sounds.value as? Int, value == 1 ? 0 : 1)
        return value == 1 ? 0 : 1
    }

    func turnPagesByKey(_ pages: [(key: String, held: XCUIElement.KeyModifierFlags, shows: String)]) -> Self {
        for page in pages {
            app.typeKey(page.key, modifierFlags: page.held)
            require(window.staticTexts[page.shows])
        }
        return self
    }

    /// Escape leads back to page 1, and the window stays.
    func escapeFromOtherDevices() -> Self {
        require(window.buttons["other devices"]).click()
        let back = require(window.buttons["back to page 1"])
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(back.disappears(within: 5))
        XCTAssertTrue(window.exists, "the window stays open")
        return self
    }

    func choose(_ item: String, inMenu menu: String, shows text: String) -> Self {
        let bar = require(app.menuBars.menuBarItems[menu])
        // A menu bar that hides itself comes when the pointer is at the top of the screen.
        window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 0, dy: -window.frame.minY)).hover()
        _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: bar)], timeout: 5)
        bar.click()
        require(app.menuBars.menuItems[item]).click()
        require(window.staticTexts[text])
        return self
    }

    /// Escape folds the plate first, then closes the window.
    func escapeTwice() -> Self {
        let mode = require(plate.buttons.firstMatch)
        mode.click()
        XCTAssertEqual(plate.buttons.count, 2, "the plate is open")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(window.exists, "the first Escape only folds the plate")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(window.disappears(within: 5), "the second Escape closes the window")
        return self
    }

    /// On page 0 the big keys choose, later the plate does.
    private func press(_ mode: String) {
        let isFirstRun = !plate.appears(within: 2)
        if isFirstRun {
            require(window.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", mode + ",")).firstMatch).click()
        } else {
            require(plate.buttons.firstMatch).click()
            require(plate.buttons[mode]).clickWhenStill()
        }
    }

    /// Changing mode relaunches: exactly one process is left, and it is new.
    func change(to mode: String) -> OneWindow {
        let old = Self.running.map(\.processIdentifier)
        press(mode)
        // An iPhone or iPad on this Mac's usb connects by itself, and then the app asks first.
        let end = window.buttons["end and switch"]
        if end.appears(within: 1) { end.click() }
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
        press(mode)
        require(window.buttons["end and switch"])
        require(stayButton).click()
        XCTAssertTrue(stayButton.disappears(within: 5), "still asking after stay")
        XCTAssertEqual(Self.running.map(\.processIdentifier), old, "stay relaunched the app")
        return self
    }

    /// Opening a copy from another folder shows the running one and quits.
    func openSecondCopy() -> Self {
        let first = Self.running
        XCTAssertEqual(first.count, 1)
        window.buttons[XCUIIdentifierCloseWindow].click()
        XCTAssertTrue(window.disappears(within: 5), "the window did not close")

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
