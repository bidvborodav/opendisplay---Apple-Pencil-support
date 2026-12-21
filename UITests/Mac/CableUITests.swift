import XCTest

/// Streams to the receiver app open on a second, cabled Mac:
/// `tools/uitest.sh cable "<receiver name>"`. Only the sender is driven here,
/// so the receiver is judged by the statistics it sends back.
final class CableUITests: XCTestCase {
    private let app = XCUIApplication()

    override func tearDown() {
        app.terminate()
    }

    func testStreamsOverCable() throws {
        continueAfterFailure = false
        let environment = ProcessInfo.processInfo.environment
        let name = environment["OD_REMOTE_RECEIVER"] ?? ""
        try XCTSkipUnless(!name.isEmpty, "no receiver named")
        let log = environment["OD_SENDER_LOG"] ?? ""
        /// Receiver reports, logged by the sender, of frames shown over the cable.
        func reports() -> [Substring] {
            ((try? String(contentsOfFile: log, encoding: .utf8)) ?? "")
                .split(separator: "\n")
                .filter { $0.contains("PHONE-STATS") && $0.contains("\"transport\":\"Cable\"")
                    && $0.range(of: "\"fps\":[1-9]", options: .regularExpression) != nil }
        }

        app.launchArguments = SenderWindow.testArguments + ["-mode", "extend"]
        app.launch()
        let sender = SenderWindow(app).verify()
        XCTAssertTrue(sender.screenRecordingGranted,
                      "“OpenDisplay UITest” may not record the screen: run pnpm test:ui:permissions")
        let before = reports().count
        _ = sender.connect(name)

        let frames = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in reports().count > before }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [frames], timeout: 40), .completed,
                       "the receiver reported no frames over the cable")
        let report = reports().last.map(String.init) ?? ""
        XCTContext.runActivity(named: "Receiver report: \(report)") { _ in }
        _ = sender.verifyOverCable().disconnect()
    }
}
