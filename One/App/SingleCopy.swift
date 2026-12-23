import AppKit

/// Two copies would both connect to the same receivers and keep taking them
/// from each other.
enum SingleCopy {
    private static let show = Notification.Name("\(Bundle.main.bundleIdentifier ?? "OpenDisplay").show")

    /// Asks the copy that already runs, if any, to show its window. True when
    /// this one must quit.
    static func handOver() -> Bool {
        // The old copy of a relaunch is on its way out.
        guard !CommandLine.arguments.contains(PermissionMonitor.relaunchArgument),
              let id = Bundle.main.bundleIdentifier,
              NSRunningApplication.runningApplications(withBundleIdentifier: id)
                  .contains(where: { $0 != .current && !$0.isTerminated }) else { return false }
        // Not `openApplication`: called from here, it finds this copy.
        DistributedNotificationCenter.default().postNotificationName(
            show, object: nil, userInfo: nil, deliverImmediately: true)
        return true
    }

    /// The running copy's side.
    static func showWindowWhenAsked() {
        DistributedNotificationCenter.default().addObserver(forName: show, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { MainWindow.show() }
        }
    }
}
