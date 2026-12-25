import XCTest

final class ODFigureLookTests: XCTestCase {
    private func tx(_ states: TransmitterState...) -> [ODFigureLook] { states.map { ODFigureLook($0) } }

    func testTransmitterScreens() {
        for state in TransmitterState.allCases {
            let look = ODFigureLook(state)
            let right: ODFigureLook.Screen = switch state {
            case .idle: .absent
            case .asleep: .closed
            case .starting, .lost, .failed: .hatched
            case .extending, .mirroring, .silent: .picture
            case .ready, .denied, .recovering, .checkDevice, .sharing: .empty
            }
            XCTAssertEqual(look.right, right, "\(state)")
            XCTAssertEqual(look.left, [.denied, .recovering].contains(state) ? .hatched : .picture, "\(state)")
        }
    }

    func testTransmitterLinks() {
        for state in TransmitterState.allCases {
            let link: ODFigureLook.Link? = switch state {
            case .idle: nil
            case .starting, .lost, .recovering: .busy
            case .failed: .bad
            case .extending, .mirroring, .sharing: .solid
            case .ready, .asleep, .silent, .denied, .checkDevice: .open
            }
            XCTAssertEqual(ODFigureLook(state).link, link, "\(state)")
        }
    }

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
        XCTAssertEqual(tx(.ready, .extending, .mirroring, .sharing).map(\.window), [.home, .across, .mirrored, .inset])
        XCTAssertEqual(ODFigureLook(.extending, windowed: true).window, .inset)
        XCTAssertEqual(ODFigureLook(.ready, windowed: true).window, .home)
        XCTAssertEqual(ODFigureLook(.extending, kind: .ipad, windowed: true).window, .across, "only a mac has a desktop of its own")
    }

    func testDashesRunOnlyWhenTheyMay() {
        XCTAssertEqual(ODFigureLook.dashPhase(at: 0.2, runs: true), 12, accuracy: 0.001)
        XCTAssertEqual(ODFigureLook.dashPhase(at: 1.0, runs: true), 12, accuracy: 0.001)
        XCTAssertEqual(ODFigureLook.dashPhase(at: 0.2, runs: false), 0)
    }
}
