import AppIntents
import Foundation

// Posted by RevealOpenDisplayIntent.perform() and observed by
// SenderController. Safe to post/observe in-process only: `openAppWhenRun`
// on the intent guarantees perform() always executes inside the host app,
// never inside the widget extension, so there is exactly one process
// involved and no App Group/XPC is needed.
extension Notification.Name {
    static let revealOpenDisplay = Notification.Name("com.peetzweg.opensidecar.revealOpenDisplay")
}

// Backs the "Reveal OpenDisplay" Control Center button. Kept dependency-free
// (Foundation + AppIntents only) because this file compiles into both the
// main app target and the OpenDisplayControl extension target — it must not
// reference SenderController, which lives only in the app target and pulls
// in AppKit/networking code that has no business in a small widget
// extension binary.
struct RevealOpenDisplayIntent: AppIntent {
    static let title: LocalizedStringResource = "Reveal OpenDisplay"
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .revealOpenDisplay, object: nil)
        return .result()
    }
}
