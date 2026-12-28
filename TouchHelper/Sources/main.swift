import AppKit

// OpenDisplay starts this program once per display, as a child:
//   <UUID>          make a touch screen for that display. Answers with one line, `ready` or
//                   `failed <why>`, then reads one line per set of fingers (see TouchFinger).
//                   When the input closes, it lifts all fingers and ends.
//   --check <UUID>  exit 0 if macOS takes touch on that display, 1 if not, 2 if there is no such display
//   --permission    exit 0 if this program may make a touch screen, 3 if not

signal(SIGPIPE, SIG_IGN) // the app may be gone when the answer is written

func fail(_ why: String, _ code: Int32) -> Never {
    print("failed \(why)")
    exit(code)
}

/// The screen with that UUID, or nil when there is none.
func screen(_ uuid: String) -> NSScreen? {
    NSScreen.screens.first { screen in
        guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID,
              let own = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return false }
        return CFUUIDCreateString(nil, own) as String? == uuid
    }
}

/// Asks a new process: one that already runs keeps the old answer. Measured on macOS 27.4.
func takesTouch(_ uuid: String) -> Bool {
    let check = Process()
    check.executableURL = Bundle.main.executableURL
    check.arguments = ["--check", uuid]
    check.standardInput = FileHandle.nullDevice // the fingers are not for the check
    guard (try? check.run()) != nil else { return false }
    check.waitUntilExit()
    return check.terminationStatus == 0
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["--permission"] { exit(CGPreflightPostEventAccess() ? 0 : 3) }
guard let given = arguments.last, let uuid = TouchReport.checkedUUID(given) else { fail("no display UUID", 64) }
guard let screen = screen(uuid) else { fail("no such display", 2) }
if arguments.first == "--check" { exit(screen.touchCapabilities.contains(.multiTouch) ? 0 : 1) }

guard CGPreflightPostEventAccess() else { fail("no permission", 3) }
guard let touch = TouchScreen(displayUUID: uuid) else { fail("no device", 4) }
let limit = Date().addingTimeInterval(3)
while !takesTouch(uuid) {
    guard Date() < limit else {
        touch.close()
        fail("not bound to the display", 5)
    }
    Thread.sleep(forTimeInterval: 0.1)
}
Thread.sleep(forTimeInterval: 1) // macOS ignores the first moments of a new device
print("ready")
fflush(stdout)
while let line = readLine() {
    // A line that cannot be read lifts everything rather than leave a finger behind.
    guard touch.send(TouchFinger.parse(line) ?? []) else {
        touch.close()
        fail("report refused", 6)
    }
}
touch.close()
