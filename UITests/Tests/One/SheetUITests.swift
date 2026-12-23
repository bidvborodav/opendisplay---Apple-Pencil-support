import XCTest

/// The frame that all pages share.
final class SheetUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var window: XCUIElement { app.windows["OpenDisplay"] }

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app.terminate() }

    func testTabsStayWhileThePageScrolls() {
        open("app-many")
        let tab = window.buttons["4 app"], quit = window.buttons["quit"]
        XCTAssertTrue(tab.waitForExistence(timeout: 3))
        let place = tab.frame, before = quit.frame
        XCTAssertEqual(place.maxY, window.frame.maxY, accuracy: 2, "the tabs are at the foot")
        XCTAssertGreaterThan(before.maxY, place.minY, "quit starts behind the tabs")
        shot(app, "tabs, top")
        window.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -400)
        XCTAssertLessThan(quit.frame.maxY, place.minY, "the last row comes out from behind them")
        XCTAssertEqual(tab.frame, place)
        shot(app, "tabs, scrolled")
        quit.click()
        XCTAssertTrue(app.staticTexts["pressed quit"].waitForExistence(timeout: 3))
    }

    func testKeyboardBringsAHiddenKeyIntoSight() throws {
        let setting = CFPreferencesCopyAppValue("AppleKeyboardUIMode" as CFString, kCFPreferencesAnyApplication) as? Int
        try XCTSkipUnless((setting ?? 0) & 2 != 0, "turn on System Settings > Keyboard > Keyboard navigation")
        open("app-many")
        let tab = window.buttons["4 app"], quit = window.buttons["quit"]
        XCTAssertTrue(tab.waitForExistence(timeout: 3))
        XCTAssertGreaterThan(quit.frame.minY, tab.frame.maxY)
        // Two modes, three places, six macs, disconnect all, logs, updates, quit. Then the tabs.
        for _ in 0..<15 { app.typeKey(.tab, modifierFlags: []) }
        XCTAssertLessThan(quit.frame.maxY, tab.frame.minY, "the page follows the focus")
        shot(app, "tabs, focus")
        app.typeKey(.space, modifierFlags: [])
        XCTAssertTrue(app.staticTexts["pressed quit"].waitForExistence(timeout: 3), "rows come before the tabs")
    }

    func testAnotherPageStartsAtItsTop() {
        open("connect-card")
        let more = window.buttons.matching(NSPredicate(format: "label BEGINSWITH 'not on mac?'")).firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: 3))
        let start = more.frame.minY
        window.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -400)
        XCTAssertLessThan(more.frame.minY, start, "this page scrolls")
        more.click()
        let back = window.buttons["back to page 1"]
        XCTAssertTrue(back.waitForExistence(timeout: 3))
        shot(app, "tabs, page 1.1")
        XCTAssertLessThan(back.frame.minY, window.frame.minY + 160)
    }

    private func open(_ view: String) {
        app.launchArguments = ["-appMode", "none", "-ui", "v2", "-view", view]
        app.launch()
        XCTAssertTrue(window.waitForExistence(timeout: 10))
    }
}
