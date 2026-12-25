import XCTest

final class PictureRulesTests: XCTestCase {
    func testNotesExplainTheChoice() {
        XCTAssertEqual(PictureRules.note(CaptureMode.extend), "each screen adds space.")
        XCTAssertEqual(PictureRules.note(CaptureMode.mirror), "each screen copies this one.")
        XCTAssertEqual(PictureRules.note(StreamQuality.best), "sends the most detail the receiver can show. start here.")
        XCTAssertEqual(PictureRules.note(StreamQuality.balanced), "sends fewer pixels, so motion is smoother.")
        XCTAssertEqual(PictureRules.note(StreamQuality.fast), "sends the fewest pixels. use it when wifi stutters.")
    }

    func testTheDrawingWarnsWhenSeveralScreensRestart() {
        for live in [0, 1] { XCTAssertNil(PictureRules.caption(live: live)) }
        for live in [2, 5] { XCTAssertEqual(PictureRules.caption(live: live), "a change here restarts every screen.") }
    }
}
