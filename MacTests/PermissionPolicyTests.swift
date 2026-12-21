import XCTest

final class PermissionPolicyTests: XCTestCase {
    private func guide(_ kind: PermissionKind, _ major: Int, _ minor: Int = 0) -> PermissionGuide {
        PermissionPolicy.guide(for: kind,
                               os: OperatingSystemVersion(majorVersion: major, minorVersion: minor,
                                                          patchVersion: 0),
                               appName: "OpenDisplay")
    }

    func testControlPaneNameFollowsTheMacOSVersion() {
        XCTAssertEqual(guide(.accessibility, 26, 5).pane, "Accessibility")
        XCTAssertEqual(guide(.accessibility, 27, 2).pane, "Device Control and Data Access")
        XCTAssertEqual(guide(.accessibility, 27, 3).pane, "System & App Protection Override")
        XCTAssertEqual(guide(.accessibility, 28).pane, "System & App Protection Override")
    }

    func testScreenPaneNameFollowsTheMacOSVersion() {
        XCTAssertEqual(guide(.screenRecording, 14).pane, "Screen Recording")
        XCTAssertEqual(guide(.screenRecording, 27, 4).pane, "Screen & System Audio Recording")
    }

    func testSystemPromptIsOfferedOnlyBeforeMacOS27_3() {
        for kind in [PermissionKind.screenRecording, .accessibility] {
            XCTAssertTrue(guide(kind, 27, 2).canPrompt)
            XCTAssertFalse(guide(kind, 27, 3).canPrompt)
        }
    }

    func testControlStepsWarnAgainstChooseAppsOn27_3() {
        let steps = guide(.accessibility, 27, 4).steps
        XCTAssertTrue(steps.contains("Override System Protections"))
        XCTAssertTrue(steps.contains("not Choose Apps"))
        XCTAssertFalse(guide(.accessibility, 26).steps.contains("Choose Apps"))
    }

    func testStaleEntryAdviceOn27_3() {
        for kind in [PermissionKind.screenRecording, .accessibility] {
            XCTAssertTrue(guide(kind, 27, 3).steps.contains("Remove it with −"))
        }
    }

    func testState() {
        XCTAssertEqual(PermissionPolicy.state(granted: true, wasGranted: false), .granted)
        XCTAssertEqual(PermissionPolicy.state(granted: false, wasGranted: false), .missing)
        XCTAssertEqual(PermissionPolicy.state(granted: false, wasGranted: true), .lost)
    }
}
