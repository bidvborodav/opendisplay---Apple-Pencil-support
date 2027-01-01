import XCTest

/// Apple's own accessibility audit, over a sample of every page. Not its contrast check, which fails
/// near-black on white: `ODPaletteTests` measures the colours.
final class AuditUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)

    override func tearDown() { app.terminate() }

    func testModePages() throws { try audit("mode", "mode-transmitter-open", "mode-asking") }
    func testConnectPages() throws { try audit("connect", "connect-device-ipad", "connect-mac-many", "connect-device-noapp", "gallery") }
    func testTransmitterPages() throws { try audit("permissions-27.3-next", "app-asking-two") }
    func testReceiverPages() throws { try audit("receive-receiving", "receive-mac", "share-on", "share-asking") }

    private func audit(_ views: String...) throws {
        for view in views {
            app.launchArguments = ["-appMode", "none", "-view", view]
            app.launch()
            XCTAssertTrue(app.windows["OpenDisplay"].appears(within: 10))
            let page = app.windows["OpenDisplay"].frame.size
            try app.performAccessibilityAudit(for: .all.subtracting(.contrast)) { issue in
                // Made by macOS: a tooltip, the Touch Bar, and the view that holds the whole sheet.
                if let element = issue.element, [.helpTag, .touchBar].contains(element.elementType)
                    || element.elementType == .group && element.frame.size == page { return true }
                XCTContext.runActivity(named: "AUDIT \(view): \(issue.compactDescription) | \(issue.element?.debugDescription.prefix(200) ?? "no element")") { _ in }
                return false
            }
            app.terminate()
        }
    }
}
