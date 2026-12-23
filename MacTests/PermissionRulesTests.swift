import XCTest

final class PermissionRulesTests: XCTestCase {
    private func row(_ permission: OnePermission, _ answer: PermissionAnswer = .missing, _ major: Int = 26, _ minor: Int = 0) -> PermissionWords {
        PermissionWords(permission, answer, os: .init(majorVersion: major, minorVersion: minor, patchVersion: 0),
                        appName: "OpenDisplay")
    }

    func testNamesFollowTheMacOSVersion() {
        XCTAssertEqual(row(.screenRecording, .missing, 14).name, "screen recording")
        XCTAssertEqual(row(.screenRecording).name, "screen & system audio recording")
        XCTAssertEqual(row(.accessibility).name, "accessibility")
        XCTAssertEqual(row(.accessibility, .missing, 27).name, "device control and data access")
        XCTAssertEqual(row(.accessibility, .missing, 27, 3).name, "system & app protection override")
        XCTAssertEqual(row(.localNetwork, .missing, 27, 3).name, "local network")
    }

    func testKeyAsksOnlyWhereMacOSShowsADialog() {
        XCTAssertEqual(row(.screenRecording, .missing, 27, 3).key, .grant)
        XCTAssertEqual(row(.accessibility, .missing, 27, 2).key, .grant)
        XCTAssertEqual(row(.accessibility, .missing, 27, 3).key, .openSettings)
        XCTAssertEqual(row(.localNetwork).key, .openSettings)
    }

    func testEachAnswerHasItsOwnKey() {
        for permission in OnePermission.allCases {
            XCTAssertNil(row(permission, .allowed).key)
            XCTAssertEqual(row(permission, .allowed).note, "allowed")
            XCTAssertEqual(row(permission, .unknown).key, .openSettings)
            XCTAssertEqual(row(permission, .relaunch).key, .relaunch)
            XCTAssertEqual(row(permission, .lost).key, row(permission).key, "reset entry is only an extra key")
        }
    }

    func testStepsOnlyWhereAPersonNeedsThem() {
        XCTAssertEqual(row(.accessibility, .missing, 27, 3).steps, [
            "press + and add OpenDisplay.",
            "choose Override System Protections, not Choose Apps.",
            "read the warning from macOS. it lists all that this permission opens up.",
        ])
        XCTAssertEqual(row(.localNetwork).steps, ["choose Local Network.", "turn on OpenDisplay."])
        XCTAssertEqual(row(.accessibility).steps, [])
        XCTAssertEqual(row(.screenRecording, .missing, 27, 3).steps, [])
        for answer in [PermissionAnswer.allowed, .unknown, .relaunch, .lost] {
            XCTAssertEqual(row(.accessibility, answer, 27, 3).steps, [], "\(answer)")
        }
    }

    func testResetIsOfferedAfterAFailedTry() {
        func offers(_ permission: OnePermission, _ answer: PermissionAnswer, tried: Bool) -> Bool {
            PermissionWords(permission, answer, tried: tried, os: .init(majorVersion: 27, minorVersion: 3, patchVersion: 0),
                            appName: "OpenDisplay").reset != nil
        }
        XCTAssertTrue(offers(.screenRecording, .missing, tried: true))
        XCTAssertTrue(offers(.accessibility, .missing, tried: true))
        XCTAssertFalse(offers(.accessibility, .missing, tried: false))
        XCTAssertFalse(offers(.localNetwork, .missing, tried: true), "it has no entry to reset")
        for answer in [PermissionAnswer.allowed, .unknown, .relaunch] {
            XCTAssertFalse(offers(.accessibility, answer, tried: true), "\(answer)")
        }
    }

    func testLostOffersResetFromTheStart() {
        let lost = row(.accessibility, .lost, 27, 3)
        XCTAssertEqual(lost.reset, "reset removes the old entry, then you allow it again.")
        XCTAssertEqual(lost.key, .openSettings)
        XCTAssertEqual(row(.screenRecording, .lost).key, .grant)
        XCTAssertNil(row(.localNetwork, .lost).reset, "it has no entry to reset")
    }

    func testAnotherPageGivesItsOwnReason() {
        func note(_ answer: PermissionAnswer) -> String {
            PermissionWords(.accessibility, answer, why: "for this page.", os: .init(majorVersion: 26, minorVersion: 0, patchVersion: 0),
                            appName: "OpenDisplay").note
        }
        XCTAssertEqual(note(.missing), "for this page.")
        XCTAssertEqual(note(.allowed), "allowed")
    }

    func testNextIsTheFirstThatNeedsWork() {
        XCTAssertEqual(OnePermission.next([:]), .screenRecording, "no answer counts as missing")
        XCTAssertEqual(OnePermission.next([.screenRecording: .relaunch, .accessibility: .missing]), .screenRecording)
        XCTAssertEqual(OnePermission.next([.screenRecording: .allowed, .accessibility: .lost]), .accessibility)
        XCTAssertEqual(OnePermission.next([.screenRecording: .allowed, .accessibility: .allowed, .localNetwork: .missing]), .localNetwork)
        XCTAssertNil(OnePermission.next([.screenRecording: .allowed, .accessibility: .allowed, .localNetwork: .unknown]),
                     "macOS does not tell, so there is nothing to do")
    }
}
