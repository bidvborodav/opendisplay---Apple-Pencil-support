import AppKit
import Combine

/// The answers of macOS, and what happens after a press. One for the window and the menu bar.
@MainActor
final class PermissionModel: ObservableObject {
    static let shared = PermissionModel()

    /// Still off after the person came back from macOS.
    @Published private(set) var tried: Set<OnePermission> = []
    let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "OpenDisplay"

    // A receiver never records its screen.
    private let monitor = PermissionMonitor(checksScreenRecording: AppMode.stored() != .receiver)
    private var asked: Set<OnePermission> = []
    /// macOS was asked for screen recording in this run. It stays silent after that.
    private var askedNow = false
    private var askedAccessibility = false
    /// The person really went to macOS. The request itself can make the app active too.
    private var left = false
    private var watches: Set<AnyCancellable> = []

    init() {
        monitor.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &watches)
        NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)
            .sink { [weak self] _ in if let self { left = !asked.isEmpty } }.store(in: &watches)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in self?.monitor.refresh(fresh: true); self?.cameBack() }.store(in: &watches)
    }

    private static let askedKey = "askedScreenRecording"
    var screenRecording: PermissionAnswer {
        .init(screen: monitor.screenRecording, check: monitor.screenCheck, asked: UserDefaults.standard.bool(forKey: Self.askedKey))
    }
    var accessibility: PermissionAnswer { .init(accessibility: monitor.accessibility) }

    func act(_ permission: OnePermission, _ key: PermissionKey) {
        tried.remove(permission)
        asked.remove(permission)
        switch (permission, key) {
        case (_, .reopen): ModeSwitch.relaunch()
        case (.screenRecording, .resetEntry): monitor.reset(.screenRecording)
        case (.localNetwork, _): PermissionMonitor.openPrivacyPane("Privacy_LocalNetwork")
        case (.screenRecording, _):
            // macOS asks once. After that only the list helps.
            guard screenRecording == .missing else {
                return PermissionMonitor.openPrivacyPane(PermissionKind.screenRecording.anchor)
            }
            asked.insert(permission)
            askedNow = true
            UserDefaults.standard.set(true, forKey: Self.askedKey)
            monitor.requestScreenRecording()
        case (.accessibility, .resetEntry): monitor.reset(.accessibility)
        case (.accessibility, .openSettings):
            asked.insert(permission)
            // From macOS 27.3 there is no dialog, but the request offers the app under "Recently Requested".
            monitor.requestAccessibility()
            // After a loss macOS can still say "trusted", and then it shows no dialog either.
            if !accessibilityGuide.canPrompt || AXIsProcessTrusted() {
                PermissionMonitor.openPrivacyPane(PermissionKind.accessibility.anchor)
            }
        }
    }

    /// Once per run, at the first touch.
    /// True when macOS shows no alert of its own, so page 3 has to say what to do.
    func askForAccessibility() -> Bool {
        guard !askedAccessibility, accessibility != .allowed else { return false }
        askedAccessibility = true
        monitor.requestAccessibility()
        return !accessibilityGuide.canPrompt
    }

    private var accessibilityGuide: PermissionGuide {
        PermissionPolicy.guide(for: .accessibility, os: ProcessInfo.processInfo.operatingSystemVersion, appName: appName)
    }

    /// Reads macOS again first: right after launch the answer is not there yet.
    func pressStep() async -> PressStep {
        await readScreenRecording()
        if screenRecording == .missing, askedNow { tried.insert(.screenRecording) }
        return pressAnswer
    }

    /// The answer of a fresh process: this one does not see that the permission was taken away.
    @discardableResult
    func readScreenRecording() async -> PermissionAnswer {
        await monitor.refresh(fresh: true)?.value
        return screenRecording
    }

    var pressAnswer: PressStep { PressStep(screenRecording, tried: tried.contains(.screenRecording)) }

    private func cameBack() {
        guard left else { return }
        left = false
        let back = asked
        asked = []
        Task {
            await monitor.refresh()?.value
            if back.contains(.screenRecording), screenRecording == .missing { tried.insert(.screenRecording) }
            if back.contains(.accessibility), accessibility == .off { tried.insert(.accessibility) }
        }
    }
}
