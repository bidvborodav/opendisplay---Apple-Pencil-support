import XCTest

/// The system's "would like to record this computer's screen" dialog. It is
/// only acted on when it names the test app, never another app's request.
final class ScreenRecordingPrompt: Screen {
    init() {
        super.init(XCUIApplication(bundleIdentifier: "com.apple.accessibility.universalAccessAuthWarn"))
    }

    private var message: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH %@", "“OpenDisplay UITest”"))
            .firstMatch
    }

    func openSystemSettings() -> SystemSettings {
        require(message)
        require(app.buttons["Open System Settings"]).click()
        return SystemSettings()
    }
}
