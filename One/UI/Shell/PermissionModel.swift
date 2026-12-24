import AppKit
import Combine

/// The answers of macOS, and what happens after a press. One for the window and the menu bar.
@MainActor
final class PermissionModel: ObservableObject {
    static let shared = PermissionModel()

    /// Still missing after the person came back from macOS.
    @Published private(set) var tried: Set<OnePermission> = []
    let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "OpenDisplay"

    // A receiver never records its screen.
    private let monitor = PermissionMonitor(checksScreenRecording: AppMode.stored() != .receiver)
    private var asked: Set<OnePermission> = []
    /// The person really went to macOS. The request itself can make the app active too.
    private var left = false
    private var watches: Set<AnyCancellable> = []

    init() {
        monitor.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &watches)
        NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)
            .sink { [weak self] _ in if let self { left = !asked.isEmpty } }.store(in: &watches)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in self?.cameBack() }.store(in: &watches)
    }

    var screenRecording: PermissionAnswer { .init(monitor.screenRecording) }
    var accessibility: PermissionAnswer { .init(monitor.accessibility) }

    func act(_ permission: OnePermission, _ key: PermissionKey) {
        tried.remove(permission)
        asked.remove(permission)
        switch (permission, key) {
        case (_, .relaunch): ModeSwitch.relaunch()
        case (.localNetwork, _): PermissionMonitor.openPrivacyPane("Privacy_LocalNetwork")
        case (.screenRecording, .resetEntry): monitor.reset(.screenRecording)
        case (.accessibility, .resetEntry): monitor.reset(.accessibility)
        case (.screenRecording, _):
            asked.insert(permission)
            monitor.requestScreenRecording()
        case (.accessibility, _):
            asked.insert(permission)
            // The request puts the app in the list, even where macOS shows no dialog.
            monitor.requestAccessibility()
            // After a loss macOS can still say "trusted", and then it shows no dialog either.
            if key == .openSettings || AXIsProcessTrusted() {
                PermissionMonitor.openPrivacyPane(PermissionKind.accessibility.anchor)
            }
        }
    }

    private func cameBack() {
        guard left else { return }
        left = false
        let back = asked
        asked = []
        Task {
            await monitor.refresh()?.value
            if back.contains(.screenRecording), screenRecording == .missing { tried.insert(.screenRecording) }
            if back.contains(.accessibility), accessibility == .missing { tried.insert(.accessibility) }
        }
    }
}
