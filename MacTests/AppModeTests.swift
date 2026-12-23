import XCTest

final class AppModeTests: XCTestCase {
    private let defaults = UserDefaults(suiteName: "AppModeTests")!
    override func setUp() { defaults.removePersistentDomain(forName: "AppModeTests") }

    func testNothingChosenOnFirstRun() { XCTAssertNil(AppMode.stored(in: defaults)) }

    func testChoiceIsRemembered() {
        AppMode.receiver.save(in: defaults)
        XCTAssertEqual(AppMode.stored(in: defaults), .receiver)
    }

    func testAsksOnlyWhenAPictureWouldEnd() {
        XCTAssertTrue(AppMode.transmitter.asksBeforeSwitching(to: .receiver, busy: true))
        XCTAssertFalse(AppMode.transmitter.asksBeforeSwitching(to: .receiver, busy: false))
        XCTAssertFalse(AppMode.transmitter.asksBeforeSwitching(to: .transmitter, busy: true))
    }
}
