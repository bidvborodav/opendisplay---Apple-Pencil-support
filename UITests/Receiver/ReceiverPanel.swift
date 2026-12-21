import AppKit
import XCTest

/// The Mac receiver's control panel.
final class ReceiverPanel: Screen {
    private var window: XCUIElement { app.windows["OpenDisplay Receiver"] }

    /// The video window the receiver opens while it is being streamed to.
    var videoWindow: XCUIElement { app.windows["OpenDisplay"] }

    /// Connected, with frames arriving, in a window that leaves the desktop usable.
    func verifyReceiving() {
        require(window.staticTexts["Connected"])
        require(videoWindow)
        let screen = NSScreen.screens.first?.frame.width ?? 0
        XCTAssertLessThan(videoWindow.frame.width, screen, "the video window is fullscreen")
        let frames = ".*×.*@ [1-9][0-9]* fps"
        let stream = window.staticTexts.matching(
            NSPredicate(format: "value MATCHES %@ OR label MATCHES %@", frames, frames)).firstMatch
        XCTAssertTrue(stream.waitForExistence(timeout: 30), "no frames arrived")
    }

    func verifyIdle() {
        require(window.staticTexts["Waiting for a Mac to connect"])
        XCTAssertTrue(videoWindow.waitForNonExistence(timeout: 10), "video window still open")
    }

    func verify() {
        require(window)
        require(window.staticTexts["OpenDisplay Receiver"])
        require(window.textFields.firstMatch)
        require(window.staticTexts["Shared mouse and keyboard"])
        require(window.staticTexts["Performance overlay"])
        XCTAssertEqual(window.switches.count, 2)
        require(window.staticTexts["Waiting for a Mac to connect"])
        require(window.buttons["Logs"])
        require(window.buttons["Quit"])
    }
}
