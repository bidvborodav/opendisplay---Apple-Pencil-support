import XCTest

/// The sender streams to the Mac receiver on this desktop: `pnpm test:ui:e2e`.
final class EndToEndUITests: XCTestCase {
    private var apps: [XCUIApplication] = []

    override func tearDown() {
        // Also after a failure: no virtual display or listener is left behind.
        apps.forEach { $0.terminate() }
    }

    func testStreamsToMacReceiver() throws {
        continueAfterFailure = false
        let path = ProcessInfo.processInfo.environment["OD_RECEIVER_APP"] ?? ""
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path), "no receiver at “\(path)”")

        let receiverApp = XCUIApplication(url: URL(fileURLWithPath: path))
        receiverApp.launchArguments = [
            "-receiverFullscreen", "<false/>", "-sharedInput", "NO",
            "-receiverName", "OpenDisplay UITest Receiver", "-SUEnableAutomaticChecks", "NO",
        ]
        let senderApp = XCUIApplication()
        // Extend: mirroring would capture the receiver's own video window.
        senderApp.launchArguments = SenderWindow.testArguments
            + ["-mode", "extend", "-host", "127.0.0.1", "-port", "9000"]
        apps = [senderApp, receiverApp]

        receiverApp.launch()
        let receiver = ReceiverPanel(receiverApp)
        receiver.verify()

        senderApp.launch()
        let sender = SenderWindow(senderApp).verify()
        XCTAssertTrue(sender.screenRecordingGranted,
                      "“OpenDisplay UITest” may not record the screen: run pnpm test:ui:permissions")
        _ = sender.connectManual("127.0.0.1:9000").verifyStreaming()
        receiver.verifyReceiving()

        // The receiver brought itself to the front.
        senderApp.activate()
        _ = sender.disconnect()
        receiver.verifyIdle()
    }
}
