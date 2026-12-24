import XCTest

/// Apple's own accessibility audit, over a sample of every page.
final class AuditUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)

    override func tearDown() { app.terminate() }

    func testModePages() throws { try audit("mode", "mode-transmitter-open", "mode-asking") }
    func testConnectPages() throws { try audit("connect", "connect-card", "gallery") }
    func testTransmitterPages() throws { try audit("picture", "permissions-27.3-next", "app-asking-two") }
    func testReceiverPages() throws { try audit("receive-receiving", "share-on", "share-asking") }

    private func audit(_ views: String...) throws {
        for view in views {
            app.launchArguments = ["-appMode", "none", "-view", view]
            app.launch()
            XCTAssertTrue(app.windows["OpenDisplay"].waitForExistence(timeout: 10))
            try app.performAccessibilityAudit { issue in
                XCTContext.runActivity(named: "AUDIT \(view): \(issue.compactDescription) | \(issue.element?.debugDescription.prefix(200) ?? "no element")") { _ in }
                return false
            }
            app.terminate()
        }
    }
}
