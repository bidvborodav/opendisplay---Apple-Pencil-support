import ScreenCaptureKit
import SwiftUI

/// Polls the permission states the app depends on so the UI can surface
/// exactly what's missing instead of failing silently.
@MainActor
final class PermissionMonitor: ObservableObject {
    @Published var screenRecording = PermissionState.missing
    @Published var accessibility = PermissionState.missing
    /// Why screen recording is missing. The old sender's check only knows `on` and `off`.
    @Published private(set) var screenCheck = ScreenRecordingCheck.unclear
    private var timer: Timer?

    /// Only the Mac that sends needs screen recording. Asking starts another process.
    private let checksScreenRecording: Bool

    init(checksScreenRecording: Bool = true) {
        self.checksScreenRecording = checksScreenRecording
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in
            Task { @MainActor in self.refresh() }
        }
    }

    var needsAttention: Bool {
        screenRecording != .granted || accessibility != .granted
    }

    /// This process reads yes, but a fresh one said no.
    private var wasOff = false

    /// `fresh`: do not trust the yes of this process. That starts another one, so not at every tick.
    /// Returns the check that is still running, if there is one.
    @discardableResult
    func refresh(fresh: Bool = false) -> Task<Void, Never>? {
        // `AXIsProcessTrusted()` stays true after a revocation; a tap doesn't.
        accessibility = state(.accessibility, granted: PortalCapture.mayTap())
        guard checksScreenRecording else { return nil }
        if CGPreflightScreenCaptureAccess() {
            guard fresh || wasOff else {
                screenRecording = state(.screenRecording, granted: true)
                return nil
            }
            return Task {
                screenCheck = await Self.askFreshProcess()
                screenRecording = PermissionPolicy.state(fresh: screenCheck, wasOff: wasOff)
                if screenRecording == .lost { wasOff = true }
            }
        } else {
            // This process keeps reading false after a grant; a new one doesn't.
            return Task {
                screenCheck = await Self.askFreshProcess()
                screenRecording = state(.screenRecording, granted: false, liveGranted: screenCheck == .on)
            }
        }
    }

    static let checkArgument = "--preflight-screen"

    /// The answer of a fresh process. The public call only says yes or no, so ask the private one,
    /// which never shows a dialog. Measured on macOS 27.4.
    static func checkScreenRecording() -> ScreenRecordingCheck {
        if CGPreflightScreenCaptureAccess() { return .on }
        typealias Preflight = @convention(c) (CFString, CFDictionary?) -> Int32
        guard let tcc = dlopen("/System/Library/PrivateFrameworks/TCC.framework/TCC", RTLD_LAZY),
              let preflight = dlsym(tcc, "TCCAccessPreflight") else { return .unclear }
        return switch unsafeBitCast(preflight, to: Preflight.self)("kTCCServiceScreenCapture" as CFString, nil) {
        case 1: .off
        case 2: .neverAsked
        default: .unclear
        }
    }

    private static func askFreshProcess() async -> ScreenRecordingCheck {
        await withCheckedContinuation { continuation in
            let check = Process()
            check.executableURL = Bundle.main.executableURL
            check.arguments = [checkArgument]
            check.terminationHandler = { continuation.resume(returning: ScreenRecordingCheck(rawValue: $0.terminationStatus) ?? .unclear) }
            do { try check.run() } catch {
                // No other process, so only the answer of this one is left.
                continuation.resume(returning: CGPreflightScreenCaptureAccess() ? .on : .unclear)
            }
        }
    }

    /// Tells the new copy that this one is quitting.
    static let relaunchArgument = "--relaunched"

    static func relaunch() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        configuration.arguments = [relaunchArgument] + PermissionPolicy.keptArguments(
            given: UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain))
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL,
                                           configuration: configuration) { app, error in
            // Not the main queue: a receiver delays quitting until its goodbye
            // is sent, and the reply arrives on the queue this would block.
            RunLoop.main.perform {
                if app != nil { NSApp.terminate(nil) }
                else { Log.info("Relaunch failed: \(error?.localizedDescription ?? "unknown")") }
            }
        }
    }

    /// Remembers a grant, so a later loss can be told apart from a first run.
    private func state(_ kind: PermissionKind, granted: Bool,
                       liveGranted: Bool = false) -> PermissionState {
        let key = "permissionGranted.\(kind.rawValue)"
        if granted || liveGranted { UserDefaults.standard.set(true, forKey: key) }
        return PermissionPolicy.state(granted: granted, liveGranted: liveGranted,
                                      wasGranted: UserDefaults.standard.bool(forKey: key))
    }

    private var askedScreenRecording = false

    /// Fire the system permission dialog on demand. Opening System Settings at
    /// the same time would cover it, so the dialog's own button does that.
    func requestScreenRecording() {
        // macOS shows the dialog once per launch; after that the request is
        // silent, so go to the pane instead of doing nothing.
        if askedScreenRecording {
            Self.openPrivacyPane(PermissionKind.screenRecording.anchor)
        } else {
            askedScreenRecording = true
            NSApp.activate(ignoringOtherApps: true)
            CGRequestScreenCaptureAccess()
        }
        refresh()
    }

    func requestAccessibility() {
        _ = InputInjector.ensureAccessibilityPermission()
        refresh()
    }

    /// Removes this app's own entry, e.g. one left by another build, so it can
    /// be asked for or added again.
    func reset(_ kind: PermissionKind) {
        guard let id = Bundle.main.bundleIdentifier else { return }
        let tccutil = Process()
        tccutil.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        tccutil.arguments = ["reset", kind == .screenRecording ? "ScreenCapture" : "Accessibility", id]
        do {
            try tccutil.run()
            tccutil.waitUntilExit()
        } catch {
            Log.info("Permission reset failed: \(error.localizedDescription)")
            return
        }
        Log.info("Permission reset for \(kind.rawValue): status \(tccutil.terminationStatus)")
        UserDefaults.standard.removeObject(forKey: "permissionGranted.\(kind.rawValue)")
        NSApp.activate(ignoringOtherApps: true)
        if kind == .screenRecording {
            // After a reset, `CGRequestScreenCaptureAccess` stays silent in this
            // process; ScreenCaptureKit asks again.
            // One call only: each one without an entry can open a dialog.
            // The timer picks up the result.
            askedScreenRecording = true
            Task { _ = try? await SCShareableContent.current }
        } else {
            Self.openPrivacyPane(kind.anchor)
            refresh()
        }
    }

    static func openPrivacyPane(_ anchor: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") {
            NSWorkspace.shared.open(url)
        }
    }
}
