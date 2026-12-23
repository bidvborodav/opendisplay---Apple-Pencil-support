import XCTest

final class ModeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override func tearDown() {
        XCUIApplication(url: OneWindow.url).terminate()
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
        _ = launch(["-appMode", "transmitter", "-host", "127.0.0.1", "-port", "9"])
            .verifyTransmitter()
            .connectManual("127.0.0.1:9")
            .askThenStay(changingTo: "receiver").verifyTransmitter()
    }

    func testSecondCopyShowsTheFirst() {
        _ = launch(["-appMode", "transmitter"])
            .verifyTransmitter()
            .openSecondCopy()
            .verifyTransmitter()
    }

    private func launch(_ arguments: [String]) -> OneWindow {
        let app = XCUIApplication(url: OneWindow.url)
        app.launchArguments = SenderWindow.testArguments + arguments
        app.launch()
        return OneWindow(app)
    }
}
