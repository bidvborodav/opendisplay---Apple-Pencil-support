import XCTest

final class ReceiverFactsTests: XCTestCase {
    func testWaiting() {
        expect(.waiting) { _ in }
        // No picture yet, so nothing to show.
        expect(.waiting) { $0.connected = true }
        // A window closed in an earlier session says nothing now.
        expect(.waiting) { $0.windowHidden = true }
    }

    func testReceiving() {
        expect(.receiving) { $0.connected = true; $0.streaming = true }
        expect(.hidden) { $0.connected = true; $0.streaming = true; $0.windowHidden = true }
    }

    func testAFailedListenerShowsOnlyWithoutASession() {
        expect(.restarting) { $0.listenerFailed = true }
        expect(.waiting) { $0.listenerFailed = true; $0.connected = true }
        expect(.receiving) { $0.listenerFailed = true; $0.connected = true; $0.streaming = true }
    }

    func testAnOldVersionOutranksThePicture() {
        for old in [ReceiverFacts.Outdated.thisMac, .otherMac] {
            expect(.update) { $0.outdated = old }
            expect(.update) {
                $0 = ReceiverFacts(connected: true, streaming: true, windowHidden: true, listenerFailed: true, outdated: old)
            }
        }
    }

    func testBorrowedInputOutranksEverything() {
        expect(.shared) {
            $0 = ReceiverFacts(connected: true, streaming: true, windowHidden: true, inputHere: true, outdated: .otherMac)
        }
    }

    func testThePicture() {
        var facts = ReceiverFacts(pictureWidth: 3024, pictureHeight: 1900, frameRate: 60)
        XCTAssertNil(facts.picture)
        facts.streaming = true
        XCTAssertEqual(facts.picture, "3024 × 1900 at 60 fps")
        facts.frameRate = nil
        XCTAssertEqual(facts.picture, "3024 × 1900")
    }

    private func expect(_ state: ReceiverState, line: UInt = #line, _ change: (inout ReceiverFacts) -> Void) {
        var facts = ReceiverFacts()
        change(&facts)
        XCTAssertEqual(ReceiverState(facts), state, line: line)
    }
}
