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

    /// Clicks the row's switch, which macOS answers with an authentication sheet.
    func toggle(_ name: String) -> AuthenticationSheet {
        require(app.switches["\(name)_Toggle"]).click()
        return AuthenticationSheet(app).verify()
    }

    /// The switch can change a moment after the sheet closes.
    func waitUntil(_ name: String, allowed: Bool) -> Bool {
        let row = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in self.isAllowed(name) == allowed }, object: nil)
        return XCTWaiter().wait(for: [row], timeout: 10) == .completed
    }

    /// Also dismisses any sheet left open.
    func close() {
        app.terminate()
    }
}
