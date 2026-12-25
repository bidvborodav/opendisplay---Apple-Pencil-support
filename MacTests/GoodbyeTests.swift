import XCTest

@MainActor
final class GoodbyeTests: XCTestCase {
    private func time(_ messages: [(@escaping () -> Void) -> Void], sound: TimeInterval) async -> TimeInterval {
        let done = expectation(description: "done"), start = Date()
        Goodbye.say(messages, sound: sound) { done.fulfill() }
        await fulfillment(of: [done], timeout: 3)
        return Date().timeIntervalSince(start)
    }

    func testNothingToSayTakesNoTime() async {
        let time = await time([], sound: 0)
        XCTAssertLessThan(time, 0.1)
    }

    func testADeadConnectionTakesHalfASecond() async {
        let time = await time([{ $0() }, { _ in }], sound: 0)
        XCTAssertEqual(time, Goodbye.messageLimit, accuracy: 0.15)
    }

    func testTheSoundPlaysToItsEnd() async {
        let time = await time([{ $0() }], sound: 0.8)
        XCTAssertEqual(time, 0.8, accuracy: 0.15)
    }

    func testNoSoundHoldsTheAppLongerThanItsLimit() async {
        let time = await time([], sound: 5)
        XCTAssertEqual(time, Goodbye.soundLimit, accuracy: 0.15)
    }
}
