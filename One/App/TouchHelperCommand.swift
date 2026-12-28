#if DEBUG
import Foundation

/// `--touch-helper <arguments>`: start the touch helper as a child of this app, as a session
/// will, and end with its exit code. Its input stays open until this app ends.
enum TouchHelperCommand {
    static func runIfAsked() {
        guard let at = CommandLine.arguments.firstIndex(of: "--touch-helper") else { return }
        let helper = Process()
        helper.executableURL = Bundle.main.bundleURL
            .appendingPathComponent("Contents/Helpers/OpenDisplay Touch.app/Contents/MacOS/OpenDisplay Touch")
        helper.arguments = Array(CommandLine.arguments.dropFirst(at + 1))
        let input = Pipe()
        helper.standardInput = input
        do { try helper.run() } catch {
            print("no helper: \(error.localizedDescription)")
            exit(1)
        }
        helper.waitUntilExit()
        print("helper ended: \(helper.terminationReason == .exit ? "exit" : "signal") \(helper.terminationStatus)")
        exit(helper.terminationStatus)
    }
}
#endif
