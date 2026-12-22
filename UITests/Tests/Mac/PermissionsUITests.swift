import AppKit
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

    /// What the Debug app itself reports. A Settings row can look on and be
    /// stale. Launching would end a running instance, so it is left alone.
    func testDevAppReportsItsPermissions() throws {
        let path = ProcessInfo.processInfo.environment["OD_DEV_APP"] ?? ""
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path), "no Debug app at “\(path)”")
        try XCTSkipUnless(NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.peetzweg.opensidecar.mac.debug").isEmpty,
            "OpenDisplay Dev is running: quit it to check what it reports")

        let app = XCUIApplication(url: URL(fileURLWithPath: path))
        app.launchArguments = SenderWindow.testArguments
        app.launch()
        defer { app.terminate() }

        let window = app.windows["OpenDisplay"]
        XCTAssertTrue(window.waitForExistence(timeout: 10))
        let texts = window.staticTexts.allElementsBoundByIndex.map { "\($0.value ?? $0.label)" }
        let buttons = window.buttons.allElementsBoundByIndex.map(\.label)
        XCTContext.runActivity(named: "Dev texts: \(texts.joined(separator: " | "))") { _ in }
        XCTContext.runActivity(named: "Dev buttons: \(buttons.joined(separator: " | "))") { _ in }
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
        let name = "OpenDisplay UITest"
        XCTAssertFalse(settings.open(.screenRecording).isAllowed(name), "already switched on")

        settings.toggle(name).cancel()
        XCTAssertTrue(settings.waitUntil(name, allowed: false), "on after Cancel")

        settings.toggle(name).waitForPerson()
        XCTAssertTrue(settings.waitUntil(name, allowed: true), "cancelled or refused at the sheet")

        app.launch()
        XCTAssertTrue(SenderWindow(app).verify().screenRecordingGranted)
    }
}
