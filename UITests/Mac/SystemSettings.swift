import AppKit
import XCTest

/// Privacy & Security panes. Rows are matched by the exact app name.
final class SystemSettings: Screen {
    enum Pane: String {
        case screenRecording = "Privacy_ScreenCapture"
        /// "System & App Protection Override" on macOS 27.3 and later.
        case appControl = "Privacy_Accessibility"
    }

    init() {
        super.init(XCUIApplication(bundleIdentifier: "com.apple.systempreferences"))
    }

    func open(_ pane: Pane) -> Self {
        NSWorkspace.shared.open(URL(string:
            "x-apple.systempreferences:com.apple.preference.security?\(pane.rawValue)")!)
        app.activate()
        return self
    }

    func isListed(_ name: String) -> Bool {
        app.staticTexts["\(name)_Title"].waitForExistence(timeout: 10)
    }

    func isAllowed(_ name: String) -> Bool {
        "\(require(app.switches["\(name)_Toggle"]).value ?? "")" == "1"
    }

    /// The Touch ID or password sheet macOS shows before it changes a switch.
    private var authentication: XCUIElement {
        app.staticTexts.matching(NSPredicate(
            format: "value CONTAINS %@", "is trying to modify your system settings")).firstMatch
    }

    /// Switches the row on. The person at the keyboard answers the
    /// authentication sheet; the test reads it and waits, never types.
    func allow(_ name: String) {
        if isAllowed(name) { return }
        app.switches["\(name)_Toggle"].click()
        if authentication.waitForExistence(timeout: 5) {
            let message = "\(authentication.value ?? "")"
            XCTContext.runActivity(named: "Read authentication sheet: \(message)") { _ in }
            XCTAssertTrue(authentication.waitForNonExistence(timeout: 120),
                          "not confirmed with Touch ID or password: \(message)")
        } else {
            XCTContext.runActivity(named: "No authentication sheet read") { _ in }
        }
        XCTAssertTrue(isAllowed(name), "“\(name)” was not switched on")
    }

    /// Also dismisses any sheet left open.
    func close() {
        app.terminate()
    }
}
