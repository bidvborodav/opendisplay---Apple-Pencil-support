import XCTest

/// The Mac's desktop on the device, with the button that opens the keyboard.
final class PictureScreen: Screen {
    enum Side { case left, right }

    /// `-advertise NO`: an OpenDisplay that runs nearby must not find the app and connect to it.
    static let testArguments = ["-advertise", "NO", "-onboardingDismissed", "YES"]

    private var button: XCUIElement { app.buttons["Keyboard"] }
    private var hideKey: XCUIElement { app.buttons["Hide Keyboard"] }
    private var screen: CGRect { app.windows.firstMatch.frame }

    @discardableResult
    func verify() -> Self {
        require(button)
        return self
    }

    /// The idle screen's title goes once there is a picture.
    func verifyNoButton() {
        XCTAssertTrue(app.staticTexts["OpenDisplay"].disappears(within: 10), "no picture")
        XCTAssertFalse(button.waitForExistence(timeout: 2), "there is a keyboard button")
    }

    // MARK: Keyboard

    func openKeyboard() -> Self {
        require(button).tap()
        require(hideKey)
        require(app.keyboards.firstMatch)
        XCTAssertTrue(button.disappears(within: 5), "the button covers the picture while the keyboard is open")
        // Shown once per simulator, over the keys.
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        return self
    }

    func hideKeyboard() -> Self {
        hideKey.tap()
        XCTAssertTrue(app.keyboards.firstMatch.disappears(within: 5), "the keyboard is still open")
        return verify()
    }

    func type(_ keys: String...) -> Self {
        for key in keys { require(app.keyboards.keys[key]).tap() }
        return self
    }

    func pressReturn() -> Self {
        require(app.keyboards.buttons["Return"]).tap()
        return self
    }

    func pressDelete() -> Self {
        require(app.keyboards.keys["delete"]).tap()
        return self
    }

    func press(_ extraKey: String, seconds: TimeInterval = 0.05) -> Self {
        require(app.buttons[extraKey]).press(forDuration: seconds)
        return self
    }

    // MARK: Button

    /// `height`: 0 at the top of the screen, 1 at the bottom.
    func dragButton(to side: Side, height: CGFloat) -> Self {
        let place = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: side == .left ? 0.2 : 0.8, dy: height))
        require(button).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1, thenDragTo: place)
        return self
    }

    @discardableResult
    func verifyButton(at side: Side, height: CGFloat, file: StaticString = #filePath, line: UInt = #line) -> Self {
        let frame = settledFrame()
        XCTAssertEqual(frame.midX < screen.midX, side == .left, "wrong side: \(frame)", file: file, line: line)
        XCTAssertEqual(frame.midY / screen.height, height, accuracy: 0.03, "wrong height: \(frame)", file: file, line: line)
        return self
    }

    /// Unused for 3 seconds, the button is a tab at the edge, with 20 points beside it that still count.
    @discardableResult
    func verifyTucks(at side: Side) -> Self {
        let tucked = XCTNSPredicateExpectation(predicate: NSPredicate { [self] _, _ in visible(button.frame) < 40 }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [tucked], timeout: 8), .completed, "still a button: \(button.frame)")
        let frame = settledFrame()
        XCTAssertEqual(visible(frame), 30, accuracy: 1, "\(frame)")
        XCTAssertEqual(frame.midX < screen.midX, side == .left, "wrong side: \(frame)")
        return self
    }

    /// In landscape the camera is halfway down one side.
    func verifyButtonClearOfCamera() {
        let frame = settledFrame()
        XCTAssertGreaterThan(abs(frame.midY - screen.midY) - frame.height / 2, 62, "beside the camera: \(frame)")
        XCTAssertTrue(screen.contains(CGPoint(x: frame.midX, y: frame.midY)))
    }

    private func visible(_ frame: CGRect) -> CGFloat { frame.intersection(screen).width }

    private func settledFrame() -> CGRect {
        var last = CGRect.null
        for _ in 0..<20 where button.frame != last {
            last = button.frame
            Thread.sleep(forTimeInterval: 0.1)
        }
        return last
    }

    // MARK: Picture

    func touchPicture(height: CGFloat) -> Self {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: height)).tap()
        return self
    }
}
