import XCTest

final class ODFigureLookTests: XCTestCase {
    func testReceiverStates() {
        for (state, left, right, link) in [
            (.waiting, .absent, .empty, .open), (.receiving, .picture, .picture, .solid),
            (.hidden, .picture, .empty, .solid), (.shared, .picture, .empty, .solid),
            (.restarting, .absent, .hatched, .busy), (.update, .absent, .hatched, .bad),
        ] as [(ReceiverState, ODFigureLook.Screen, ODFigureLook.Screen, ODFigureLook.Link)] {
            let look = ODFigureLook(state)
            XCTAssertEqual(look.left, left, "\(state)")
            XCTAssertEqual(look.right, right, "\(state)")
            XCTAssertEqual(look.link, link, "\(state)")
        }
    }

    func testTheOldMacIsHatched() {
        XCTAssertEqual(ODFigureLook(.update).right, .hatched)
        let other = ODFigureLook(.update, otherIsOld: true)
        XCTAssertEqual([other.left, other.right], [.hatched, .empty])
        XCTAssertEqual(other.link, .bad)
    }

    func testWhereTheWindowIs() {
        XCTAssertEqual([.waiting, .receiving, .shared].map { ODFigureLook($0).window }, [.home, .across, .inset])
        XCTAssertEqual(ODFigureLook(.receiving, windowed: true).window, .inset)
        XCTAssertEqual(ODFigureLook(.waiting, windowed: true).window, .home)
    }

    func testDashesRunOnlyWhenTheyMay() {
        XCTAssertEqual(ODFigureLook.dashPhase(at: 0.2, runs: true), 12, accuracy: 0.001)
        XCTAssertEqual(ODFigureLook.dashPhase(at: 1.0, runs: true), 12, accuracy: 0.001)
        XCTAssertEqual(ODFigureLook.dashPhase(at: 0.2, runs: false), 0)
    }
}
