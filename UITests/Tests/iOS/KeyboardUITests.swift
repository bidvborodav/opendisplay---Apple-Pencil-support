import XCTest

/// The keyboard button and typing. The test plays the Mac.
final class KeyboardUITests: XCTestCase {
    private var mac: FakeMac!

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() {
        mac?.disconnect()
        XCUIApplication().terminate()
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Typing

    func testTypedKeysReachTheMac() throws {
        let picture = try launch().openKeyboard().type("h", "i").pressDelete().pressReturn()
        mac.verifyTyped("hi<delete><return>")
        _ = picture.pressDelete()
        mac.verifyTyped("hi<delete><return><delete>")   // nothing left in the device's own field
    }

    func testExtraKeys() throws {
        _ = try launch().openKeyboard()
            .press("Escape").press("Tab").press("Left").press("Up").press("Down").press("Right")
        mac.verifyTyped("<escape><tab><left><up><down><right>")
    }

    func testOnlyArrowsRepeatWhileHeld() throws {
        let picture = try launch().openKeyboard().press("Escape", seconds: 1.2)
        mac.verifyTyped("<escape>")
        mac.forget()
        _ = picture.press("Left", seconds: 1.2)
        let arrows = mac.typed
        XCTAssertGreaterThan(arrows.components(separatedBy: "<left>").count, 4, arrows)
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertEqual(mac.typed, arrows, "still repeating after the finger lifted")
    }

    func testHidingBringsTheButtonBack() throws {
        _ = try launch().openKeyboard().hideKeyboard().openKeyboard().type("a")
        mac.verifyTyped("a")
    }

    /// The touched place stays in view above the keyboard, and the picture keeps its size.
    /// The picture is 16:9: in portrait it fills the screen from 0.37 to 0.63 of its height.
    func testThePictureMovesUpForThePlaceTouchedLast() throws {
        let picture = try launch()
        let high = try touch(picture, 0.4), low = try touch(picture, 0.45)
        _ = picture.touchPicture(height: 0.6).openKeyboard()
        Thread.sleep(forTimeInterval: 0.5)   // it moves for a quarter of a second
        let highNow = try touch(picture, 0.4), lowNow = try touch(picture, 0.45)
        XCTAssertGreaterThan(highNow - high, 0.1, "the picture did not move up")
        XCTAssertEqual(lowNow - highNow, low - high, accuracy: 0.03, "the picture changed its size")
    }

    // MARK: The button

    func testTheButtonStaysWhereItWasDragged() throws {
        _ = try launch()
            .dragButton(to: .right, height: 0.3).verifyButton(at: .right, height: 0.3)
            .dragButton(to: .left, height: 0.7).verifyButton(at: .left, height: 0.7)
        mac.disconnect()
        try launch().verifyButton(at: .left, height: 0.7)
    }

    func testTheUnusedButtonTucksIntoATab() throws {
        let picture = try launch()
        for side in [PictureScreen.Side.left, .right] {
            _ = picture.dragButton(to: side, height: 0.4).verifyTucks(at: side).openKeyboard().hideKeyboard()
        }
    }

    func testInLandscapeTheButtonStaysClearOfTheCamera() throws {
        let picture = try launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        for side in [PictureScreen.Side.left, .right] {
            picture.dragButton(to: side, height: 0.45).verifyButtonClearOfCamera()
        }
        _ = picture.openKeyboard().type("a")
        mac.verifyTyped("a")
    }

    func testNoButtonUnlessTheMacTakesTyping() throws {
        try launch(typing: false, expectingButton: false).verifyNoButton()
    }

    func testTheSettingTurnsTheButtonOff() throws {
        try launch(["-keyboardButton", "NO"], expectingButton: false).verifyNoButton()
    }

    // MARK: -

    private func touch(_ picture: PictureScreen, _ height: CGFloat) throws -> Double {
        mac.forget()
        _ = picture.touchPicture(height: height)
        return try mac.lastTouch()
    }

    private func launch(_ arguments: [String] = [], typing: Bool = true, expectingButton: Bool = true) throws -> PictureScreen {
        let app = XCUIApplication()
        app.terminate()
        let port = UInt16.random(in: 20_000..<49_000)   // a simulator shares the Mac's ports
        app.launchArguments = ["-testPort", "\(port)", "-onboardingDismissed", "YES"] + arguments
        app.launch()
        mac = try FakeMac(port: port, typing: typing)
        mac.connect()
        let picture = PictureScreen(app)
        return expectingButton ? picture.verify() : picture
    }
}
