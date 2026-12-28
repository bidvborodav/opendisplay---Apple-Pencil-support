import XCTest

final class FingerTrackerTests: XCTestCase {
    private final class Touch {}
    private let (one, two) = (Touch(), Touch())
    private var tracker = FingerTracker()

    private func update(_ down: [(Touch, Double)], pen: Bool = false, offer: Int? = 1) -> [TouchFinger]? {
        tracker.update(down.map { (ObjectIdentifier($0.0), $0.1, 0.5) }, penDown: pen, offer: offer)
    }

    private func finger(_ id: Int, _ x: Double) -> TouchFinger { .init(id: id, x: x, y: 0.5) }

    func testEveryFingerIsListedUnderItsOwnID() {
        XCTAssertEqual(update([(one, 0.1)]), [finger(1, 0.1)])
        XCTAssertEqual(update([(one, 0.1), (two, 0.8)]), [finger(1, 0.1), finger(2, 0.8)])
        XCTAssertEqual(update([(two, 0.7)]), [finger(2, 0.7)])
        XCTAssertEqual(update([]), [], "the last lift is sent")
        XCTAssertNil(update([]), "once")
        XCTAssertEqual(update([(one, 0.1)]), [finger(3, 0.1)], "a new touch is a new finger")
    }

    func testAFingerThatDoesNotMoveIsNotSentAgain() {
        XCTAssertNotNil(update([(one, 0.1)]))
        XCTAssertNil(update([(one, 0.1)]))
    }

    func testWithoutAnOfferNothingIsSent() {
        XCTAssertNil(update([(one, 0.1)], offer: nil))
        XCTAssertFalse(tracker.isNative)
    }

    func testAnOfferWaitsForTheNextGesture() {
        XCTAssertNil(update([(one, 0.1)], offer: nil))
        XCTAssertNil(update([(one, 0.2), (two, 0.8)]))
        XCTAssertFalse(tracker.isNative, "the gesture stays with the old code to its end")
        XCTAssertNil(update([]))
        XCTAssertFalse(tracker.isNative, "also for the lift")
        XCTAssertNotNil(update([(one, 0.1)]))
        XCTAssertTrue(tracker.isNative)
    }

    func testAGestureDoesNotOutliveItsOffer() {
        XCTAssertNotNil(update([(one, 0.1)]))
        XCTAssertEqual(update([(one, 0.2)], offer: nil), [])
        XCTAssertTrue(tracker.isNative, "the old code does not get the finger either")
        XCTAssertNil(update([(one, 0.3)], offer: 2), "nor does the next offer")
        XCTAssertNil(update([], offer: 2))
        XCTAssertEqual(update([(one, 0.4)], offer: 2)?.count, 1)
    }

    func testThePenLiftsRestingFingers() {
        XCTAssertNotNil(update([(one, 0.1)]))
        XCTAssertEqual(update([(one, 0.1)], pen: true), [])
        XCTAssertNil(update([(one, 0.2)]), "a hand that still rests there does nothing after the pen")
        XCTAssertEqual(update([(one, 0.2), (two, 0.8)]), [finger(2, 0.8)], "a new finger does")
    }

    func testLeavingTheForegroundLiftsAll() {
        XCTAssertFalse(tracker.liftAll())
        XCTAssertNotNil(update([(one, 0.1)]))
        XCTAssertTrue(tracker.liftAll())
        XCTAssertNil(update([(one, 0.2)]))
        XCTAssertFalse(tracker.liftAll())
    }
}
