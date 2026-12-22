import XCTest

/// The sender's control window (Dock presentation).
final class SenderWindow: Screen {
    static let testArguments = ["-presentation", "dock", "-autostart", "NO",
                                "-SUEnableAutomaticChecks", "NO"]

    private var window: XCUIElement { app.windows["OpenDisplay"] }
    private var quitButton: XCUIElement { window.buttons["Quit"] }
    private var disconnectAllButton: XCUIElement { window.buttons["Disconnect All"] }

    @discardableResult
    func verify() -> Self {
        require(window)
        require(window.staticTexts["OpenDisplay"])
        require(window.radioButtons["Extend"])
        require(window.radioButtons["Mirror"])
        require(window.staticTexts["Quality"])
        require(window.staticTexts["Show app in"])
        require(window.staticTexts["Screen Recording"])
        require(window.staticTexts["Accessibility"])
        require(quitButton)
        return self
    }

    /// Connect the row of the `-host`/`-port` endpoint, and no other device.
    func connectManual(_ endpoint: String) -> Self {
        connect("Manual (\(endpoint))")
    }

    /// Connect the device row with this exact title, and no other.
    func connect(_ title: String) -> Self {
        require(window.staticTexts[title])
        let connect = button("Connect", inRowOf: title)
        XCTAssertNotNil(connect, "no Connect button")
        connect?.click()
        return self
    }

    /// A granted permission has no "Grant…" button in its row.
    var screenRecordingGranted: Bool {
        require(window.staticTexts["Screen Recording"])
        return button("Grant…", inRowOf: "Screen Recording") == nil
    }

    func requestScreenRecording() -> ScreenRecordingPrompt {
        require(window.staticTexts["Screen Recording"])
        let grant = button("Grant…", inRowOf: "Screen Recording")
        XCTAssertNotNil(grant, "Screen Recording is already granted")
        grant?.click()
        return ScreenRecordingPrompt()
    }

    /// The session row reads "<transport> · <status>".
    func verifyStreaming() -> Self {
        let streaming = text(containing: "· Extending")
        XCTAssertTrue(streaming.waitForExistence(timeout: 30),
                      text(containing: "Screen Recording permission needed").exists
                          ? "Screen Recording is missing for “OpenDisplay UITest”: run pnpm test:ui:permissions"
                          : "no stream started")
        return self
    }

    /// Only the transport: a session that moved onto the cable reads
    /// "Cable · Connected to …", not "Extending".
    func verifyOverCable() -> Self {
        XCTAssertTrue(text(containing: "Cable · ").waitForExistence(timeout: 10), "not on the cable")
        return self
    }

    func disconnect() -> Self {
        require(disconnectAllButton).click()
        XCTAssertTrue(disconnectAllButton.waitForNonExistence(timeout: 10), "still connected")
        require(window.staticTexts["Idle"])
        return self
    }

    /// SwiftUI rows are flat in the tree: pick the button level with the text.
    private func button(_ name: String, inRowOf text: String) -> XCUIElement? {
        let y = window.staticTexts[text].frame.midY
        return window.buttons.matching(identifier: name).allElementsBoundByIndex
            .first { abs($0.frame.midY - y) < 20 }
    }

    private func text(containing part: String) -> XCUIElement {
        window.staticTexts.matching(
            NSPredicate(format: "value CONTAINS %@ OR label CONTAINS %@", part, part)
        ).firstMatch
    }
}
