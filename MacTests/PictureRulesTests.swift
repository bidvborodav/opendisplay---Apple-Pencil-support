import XCTest

final class PictureRulesTests: XCTestCase {
    func testNotesExplainTheChoice() {
        for live in [0, 1] {
            XCTAssertEqual(PictureRules.note(CaptureMode.extend, live: live), "each screen adds space.")
            XCTAssertEqual(PictureRules.note(CaptureMode.mirror, live: live), "each screen copies this one.")
            XCTAssertEqual(PictureRules.note(StreamQuality.best, live: live), "sends the most detail the receiver can show. start here.")
            XCTAssertEqual(PictureRules.note(StreamQuality.balanced, live: live), "sends fewer pixels, so motion is smoother.")
            XCTAssertEqual(PictureRules.note(StreamQuality.fast, live: live), "sends the fewest pixels. use it when wifi stutters.")
        }
    }

    func testNotesWarnWhenSeveralScreensRestart() {
        let warning = "changes every screen. each one restarts."
        for mode in [CaptureMode.extend, .mirror] { XCTAssertEqual(PictureRules.note(mode, live: 2), warning) }
        for quality in StreamQuality.allCases { XCTAssertEqual(PictureRules.note(quality, live: 3), warning) }
    }
}
