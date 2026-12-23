import XCTest

final class ModeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override func tearDown() {
        XCUIApplication(bundleIdentifier: OneWindow.bundleID).terminate()
    }

    func testChoosesAndChangesMode() {
        // An unknown mode reads as "not chosen yet", whatever an earlier run saved.
        launch(["-appMode", "none"])
            .verifyFirstRun()
            .change(to: "receiver").verifyReceiver()
            .change(to: "transmitter").verifyTransmitter()
            .change(to: "receiver").verifyReceiver()
    }

    func testAsksBeforeEndingASession() {
        // Nothing listens on port 9: the session keeps trying, which counts as busy.
        let window = launch(["-appMode", "transmitter", "-host", "127.0.0.1", "-port", "9"])
            .verifyTransmitter()
        _ = SenderWindow(window.app).connectManual("127.0.0.1:9")
        _ = window.askThenStay(changingTo: "receiver").verifyTransmitter()
    }

    private func launch(_ arguments: [String]) -> OneWindow {
        let app = XCUIApplication()
        app.launchArguments = SenderWindow.testArguments + arguments
        app.launch()
        return OneWindow(app)
    }
}
