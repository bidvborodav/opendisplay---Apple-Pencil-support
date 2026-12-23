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
        XCTAssertTrue(element.waitForExistence(timeout: 10), "missing: \(element)",
                      file: file, line: line)
        return element
    }
}
