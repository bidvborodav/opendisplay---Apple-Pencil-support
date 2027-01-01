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

    func testAsksBeforeEndingASession() throws {
        // Nothing listens on port 9: the session keeps trying, which counts as busy.
        _ = try launch(["-appMode", "transmitter", "-host", "127.0.0.1", "-port", "9"])
            .verifyTransmitter()
            .connectManual("127.0.0.1:9")
            .askThenStay(changingTo: "receiver").verifyTransmitter()
    }

    func testTheTransmittersPages() {
        _ = launch(["-appMode", "transmitter"])
            .verifyTransmitter()
            .openOtherDevicesAndReturn()
            .turnPages([("2 permissions", "permissions"), ("3 app", "logs"), ("1 connect", "connect")])
            .escapeTwice()
    }

    func testTheReceiversPages() {
        _ = launch(["-appMode", "receiver"])
            .verifyReceiver()
            .turnPages([("2 app", "logs"), ("1 receive", "receive")])
            .escapeTwice()
    }

    /// Nothing has the focus yet: the keys work at once.
    func testNumberKeysTurnThePages() {
        _ = launch(["-appMode", "transmitter"])
            .verifyTransmitter()
            .turnPagesByKey([("2", [], "permissions"), ("3", .command, "logs"), ("1", [], "connect")])
            .escapeFromOtherDevices()
            .escapeTwice()
    }

    func testTheViewMenuListsThePages() {
        _ = launch(["-appMode", "receiver"])
            .verifyReceiver()
            .choose("app", inMenu: "View", shows: "logs")
    }

    func testSecondCopyShowsTheFirst() {
        _ = launch(["-appMode", "transmitter"])
            .verifyTransmitter()
            .openSecondCopy()
            .verifyTransmitter()
    }

    func testTheSoundsSwitchKeepsItsChoice() {
        for (mode, page) in [("transmitter", "3 app"), ("receiver", "2 app")] {
            let new = launch(["-appMode", mode]).turnSounds(on: page)
            _ = launch(["-appMode", mode]).turnSounds(on: page, expecting: new)
        }
    }

    private func launch(_ arguments: [String]) -> OneWindow {
        let app = XCUIApplication(url: OneWindow.url)
        app.launchArguments = SenderWindow.testArguments + arguments
        app.launch()
        return OneWindow(app)
    }
}
