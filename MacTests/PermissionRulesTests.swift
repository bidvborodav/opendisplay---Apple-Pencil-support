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

    func testEachAnswerHasItsOwnKey() {
        for permission in OnePermission.allCases {
            XCTAssertNil(row(permission, .allowed).key)
            XCTAssertEqual(row(permission, .allowed).note, permission.does)
            for answer in [PermissionAnswer.missing, .off, .unknown] {
                XCTAssertEqual(row(permission, answer).key, .openSettings, "\(answer)")
            }
            XCTAssertEqual(row(permission, .relaunch).key, .reopen)
        }
    }

    func testStepsOnlyWhereAPersonNeedsThem() {
        let list = "turn on OpenDisplay in the list."
        for answer in [PermissionAnswer.missing, .off] {
            XCTAssertEqual(row(.screenRecording, answer, 27, 3).steps, [list, "come back and press reopen."])
            XCTAssertEqual(row(.accessibility, answer, 27, 2).steps, [list])
            XCTAssertEqual(row(.accessibility, answer, 27, 3).steps, [
                "press + and choose OpenDisplay.",
                "choose Override System Protections, not Choose Apps.",
                "read the warning from macOS. it lists all that this permission opens up.",
            ])
            XCTAssertEqual(row(.localNetwork, answer).steps, ["choose Local Network.", "turn on OpenDisplay."])
        }
        for answer in [PermissionAnswer.allowed, .unknown, .relaunch] {
            XCTAssertEqual(row(.accessibility, answer, 27, 3).steps, [], "\(answer)")
        }
    }

    func testTheNoteSaysWhatItDoes() {
        for answer in [PermissionAnswer.missing, .off, .unknown] {
            XCTAssertEqual(row(.screenRecording, answer).note, OnePermission.screenRecording.does)
            XCTAssertEqual(row(.localNetwork, answer).note, OnePermission.localNetwork.does, "not how macOS behaves")
            XCTAssertEqual(row(.accessibility, answer).note,
                           OnePermission.accessibility.does + " it is optional, and the picture works without it.")
        }
        XCTAssertEqual(row(.screenRecording, .relaunch).note, "allowed. reopen OpenDisplay to use it.")
    }

    /// The drawing must never look allowed when it is not, or off when nobody knows.
    func testTheDrawingAndItsWordsFollowTheAnswer() {
        let all: [(PermissionAnswer, PermissionAnswer.Look, String)] = [
            (.allowed, .on, "allowed"), (.missing, .off, "off"), (.off, .off, "off"),
            (.relaunch, .off, "allowed after a reopen"), (.unknown, .unknown, "macOS does not say if it is allowed"),
        ]
        for (answer, look, spoken) in all {
            XCTAssertEqual(answer.look, look, "\(answer)")
            XCTAssertEqual(answer.spoken, spoken, "\(answer)")
        }
    }

    /// Measured on 27.4: with another signature the old entry stays on in the list. macOS asks, and still says "never asked".
    func testACopyThatMacOSDoesNotRecognise() {
        let words = PermissionWords(.screenRecording, .missing, tried: true, os: .init(majorVersion: 27, minorVersion: 3, patchVersion: 0),
                                    appName: "OpenDisplay")
        XCTAssertEqual(words.note, "macOS does not recognise this copy of OpenDisplay. reset, then allow it again.")
        XCTAssertEqual(words.key, .resetEntry, "the list says on, so it would mislead")
        XCTAssertEqual(words.steps, [])
    }

    func testAPressOnADeviceDoesWhatHelps() {
        XCTAssertEqual(PressStep(.allowed, tried: false), .connect)
        XCTAssertEqual(PressStep(.missing, tried: false), .ask)
        XCTAssertEqual(PressStep(.off, tried: false), .openSettings, "macOS asks only once")
        XCTAssertEqual(PressStep(.relaunch, tried: false), .reopen)
        XCTAssertEqual(PressStep(.missing, tried: true), .reset, "the list can say on, so it would mislead")
    }

    func testTheExtraResetIsOnlyForAccessibilityAfterAFailedTry() {
        for permission in OnePermission.allCases {
            for answer in [PermissionAnswer.allowed, .missing, .off, .unknown, .relaunch] {
                for tried in [false, true] {
                    let words = PermissionWords(permission, answer, tried: tried, os: .init(majorVersion: 27, minorVersion: 3, patchVersion: 0),
                                                appName: "OpenDisplay")
                    XCTAssertEqual(words.reset != nil, permission == .accessibility && answer == .off && tried, "\(permission) \(answer) \(tried)")
                }
            }
        }
    }

    func testScreenRecordingAnswer() {
        func answer(_ state: PermissionState, _ check: ScreenRecordingCheck, asked: Bool = false) -> PermissionAnswer {
            PermissionAnswer(screen: state, check: check, asked: asked)
        }
        XCTAssertEqual(answer(.granted, .unclear), .allowed)
        XCTAssertEqual(answer(.needsRelaunch, .on), .relaunch)
        XCTAssertEqual(answer(.missing, .off), .off)
        XCTAssertEqual(answer(.lost, .neverAsked, asked: true), .missing, "macOS asks again, so the app must too")
        XCTAssertEqual(answer(.missing, .unclear), .missing)
        XCTAssertEqual(answer(.missing, .unclear, asked: true), .off, "without the private call the app remembers")
        XCTAssertEqual(answer(.lost, .unclear), .off, "it was granted, so macOS asked before")
    }

    func testAnotherPageGivesItsOwnReason() {
        func note(_ answer: PermissionAnswer) -> String {
            PermissionWords(.accessibility, answer, why: "for this page.", os: .init(majorVersion: 26, minorVersion: 0, patchVersion: 0),
                            appName: "OpenDisplay").note
        }
        XCTAssertEqual(note(.off), "for this page.")
        XCTAssertEqual(note(.allowed), "for this page.")
    }

    func testNextIsTheFirstThatNeedsWork() {
        XCTAssertEqual(OnePermission.allCases, [.localNetwork, .screenRecording, .accessibility], "the order in which people meet them")
        XCTAssertEqual(OnePermission.next([:]), .localNetwork, "no answer counts as missing")
        XCTAssertEqual(OnePermission.next([.localNetwork: .unknown, .screenRecording: .relaunch, .accessibility: .off]), .screenRecording)
        XCTAssertEqual(OnePermission.next([.localNetwork: .allowed, .screenRecording: .allowed, .accessibility: .off]), .accessibility)
        XCTAssertEqual(OnePermission.next([.localNetwork: .missing, .screenRecording: .off]), .localNetwork)
        XCTAssertNil(OnePermission.next([.screenRecording: .allowed, .accessibility: .allowed, .localNetwork: .unknown]),
                     "macOS does not tell, so there is nothing to do")
    }
}
