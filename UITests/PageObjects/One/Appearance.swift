import XCTest

extension XCTestCase {
    /// Switches light, dark, light, then puts this Mac's own setting back.
    func inLightAndDark(_ check: (String, @escaping (CGFloat) -> Bool) -> Void) {
        // XCUITest switches the whole Mac and waits for every open app. One that
        // answers late, such as a mail app, says nothing about this one.
        let otherApps = XCTExpectedFailure.Options()
        otherApps.isStrict = false
        otherApps.issueMatcher = {
            $0.compactDescription.contains("Unable to update application state promptly")
                && !$0.compactDescription.contains("com.peetzweg.opensidecar")
        }
        XCTExpectFailure("another app was slow to change appearance", options: otherApps)
        let before = XCUIDevice.shared.appearance
        addTeardownBlock { XCUIDevice.shared.appearance = before }
        for (appearance, name, isRight) in [
            (.light, "light", { $0 > 0.95 }), (.dark, "dark", { $0 < 0.15 }), (.light, "light again", { $0 > 0.95 }),
        ] as [(XCUIDevice.Appearance, String, (CGFloat) -> Bool)] {
            XCUIDevice.shared.appearance = appearance
            check(name, isRight)
        }
    }

    func shot(_ app: XCUIApplication, _ name: String) {
        let picture = XCTAttachment(screenshot: app.windows["OpenDisplay"].screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
