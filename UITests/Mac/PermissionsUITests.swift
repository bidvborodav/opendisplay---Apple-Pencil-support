import XCTest

/// Run with `pnpm test:ui:permissions`; the other commands skip these.
final class PermissionsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        SystemSettings().close()
    }

    override func tearDown() {
        SystemSettings().close()
    }

    /// Read-only: it never switches anything for the developer's Debug app.
    func testDevAppKeepsItsPermissions() {
        let settings = SystemSettings().open(.screenRecording)
        XCTAssertTrue(settings.isAllowed("OpenDisplay Dev"), "Screen Recording is off")
        XCTAssertTrue(settings.open(.appControl).isListed("OpenDisplay Dev"),
                      "not listed under System & App Protection Override")
    }

    func testGrantScreenRecording() {
        let app = XCUIApplication()
        app.launchArguments = SenderWindow.testArguments
        app.launch()

        let sender = SenderWindow(app).verify()
        XCTAssertFalse(sender.screenRecordingGranted, "reset did not take effect")
        let settings = sender.requestScreenRecording().openSystemSettings()
        // Quit first, or macOS asks to "Quit & Reopen" after the switch.
        app.terminate()
        settings.open(.screenRecording).allow("OpenDisplay UITest")

        app.launch()
        XCTAssertTrue(SenderWindow(app).verify().screenRecordingGranted)
    }
}
