import XCTest

/// Base of every page object: the app under test and waiting for its elements.
/// Selectors live in the page objects, never in the tests.
class Screen {
    let app: XCUIApplication

    init(_ app: XCUIApplication) {
        self.app = app
    }

    @discardableResult
    func require(_ element: XCUIElement,
                 file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        XCTAssertTrue(element.appears(within: 10), "missing: \(element)",
                      file: file, line: line)
        return element
    }
}

extension XCUIElement {
    /// XCUITest's own wait looks for the first time after a second, also when the element is already there.
    /// `firstMatch` answers in 13 ms instead of 55, but it does not see headings.
    func appears(within seconds: TimeInterval) -> Bool {
        firstMatch.exists || exists || waitForExistence(timeout: seconds)
    }
    func disappears(within seconds: TimeInterval) -> Bool {
        !exists || waitForNonExistence(timeout: seconds)
    }

    #if os(macOS)
    /// A click on something that still moves lands where it was.
    func clickWhenStill() {
        var last = CGRect.null
        for _ in 0..<20 where frame != last {
            last = frame
            Thread.sleep(forTimeInterval: 0.1)
        }
        click()
    }

    /// A plain click first asks every app with a window at that spot. WindowManager never answers,
    /// and that costs a minute.
    func clickCentre() { coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click() }
    #endif
}
