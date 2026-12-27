import AppKit
import ApplicationServices

let arguments = Array(CommandLine.arguments.dropFirst())
let modes = ["--selftest", "--control", "--permission", "--displays", "--attach", "--run", "--hold", "--cycle"]
guard let mode = arguments.first(where: modes.contains) else {
    print("Usage: \(modes.joined(separator: " | ")) [--display <id>]. See README.md.")
    exit(64)
}
if mode == "--selftest" { exit(TouchReport.selftest() ? 0 : 1) }
if mode == "--displays" {
    for screen in NSScreen.screens {
        let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] ?? "?"
        print("\(id)  \(screen.localizedName)  \(screen.frame)  touch: \(screen.touchCapabilities.contains(.multiTouch))")
    }
    exit(0)
}

/// Ends the app even if the main thread is stuck; the kernel then removes the device.
let watchdog = DispatchSource.makeTimerSource(queue: .global())
watchdog.schedule(deadline: .now() + 60)
watchdog.setEventHandler {
    SpikeLog.write("watchdog: 60 seconds are over")
    exit(2)
}
watchdog.resume()

@MainActor
func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

@MainActor
func waitUntil(_ limit: Double, _ condition: () -> Bool) async -> Bool {
    let end = Date().addingTimeInterval(limit)
    while !condition() {
        if Date() > end { return false }
        await pause(0.05)
    }
    return true
}

@MainActor
struct Spike {
    let display: SpikeDisplay
    let screen: NSScreen
    let test: TestWindow
    var touch: TouchScreen?

    /// A screen point in the display's 0...1 range, from the top left.
    func contact(_ id: Int, _ point: NSPoint) -> TouchReport.Contact {
        .init(id: id, x: (point.x - screen.frame.minX) / screen.frame.width,
              y: (screen.frame.maxY - point.y) / screen.frame.height)
    }

    func tap(_ point: NSPoint) async {
        if let touch {
            touch.send([contact(0, point)])
            await pause(0.08)
            touch.send([])
        } else {
            // The control: the same tap as a mouse click inside this app.
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                NSApp.postEvent(NSEvent.mouseEvent(
                    with: type, location: test.window.convertPoint(fromScreen: point), modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: test.window.windowNumber,
                    context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!, atStart: false)
            }
        }
        await pause(0.7)
    }

    func checks() async {
        let pointer = CGEvent(source: nil)?.location ?? .zero

        Seen.reset()
        await tap(test.padCenter)
        SpikeLog.write("check 2: \(Seen.directTouches > 0 && Seen.mouseDowns == 0 ? "PASS" : "FAIL") (\(Seen.summary))")

        Seen.reset()
        await tap(test.buttonCenter)
        let now = CGEvent(source: nil)?.location ?? .zero
        let pressed = Seen.presses == 1 && Seen.mouseDowns == 0 && now == pointer
        SpikeLog.write("check 3: \(pressed ? "PASS" : "FAIL") (\(Seen.summary); pointer \(pointer) → \(now))")
        guard let touch else { return }

        Seen.reset()
        let center = test.padCenter
        for step in 0...30 {
            let reach = 40 + Double(step) * 4
            touch.send([contact(0, NSPoint(x: center.x - reach, y: center.y)),
                        contact(1, NSPoint(x: center.x + reach, y: center.y))])
            await pause(1.0 / 60)
        }
        touch.send([])
        await pause(0.5)
        SpikeLog.write("pinch: \(Seen.pinches > 0 ? "PASS" : "FAIL") (\(Seen.summary))")

        test.logCloseButton("before")
        Survey.log("before", display: display.id)
        SpikeLog.write("hold: test window")
        touch.send([contact(0, test.closeCenter)])
        await pause(1.5)
        Survey.log("held", display: display.id)
        let enlarged = Survey.enlargedCloseButton
        SpikeLog.write("check 4: \((enlarged?.width ?? 0) > test.closeSize.width ? "PASS" : "FAIL") "
            + "(close button \(test.closeSize), under the finger \(enlarged.map { "\($0)" } ?? "not enlarged"))")
        await pause(1.5)
        test.logCloseButton("held")
        await liftAway(from: test.closeCenter, touch)
        test.logCloseButton("after")
        Survey.log("after", display: display.id)
        await holdTextEdit(touch)
    }

    /// Slide off the button before lifting, so that the window stays open.
    func liftAway(from point: NSPoint, _ touch: TouchScreen) async {
        for step in 1...20 {
            touch.send([contact(0, NSPoint(x: point.x + Double(step) * 12, y: point.y - Double(step) * 12))])
            await pause(1.0 / 60)
        }
        touch.send([])
        await pause(0.7)
    }

    /// The same hold on a system app, built with the SDK of this macOS.
    func holdTextEdit(_ touch: TouchScreen) async {
        let id = "com.apple.TextEdit"
        let wasRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty
        let file = SpikeLog.folder.appendingPathComponent("Touch Spike.txt")
        try? "Touch spike".write(to: file, atomically: true, encoding: .utf8)
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id),
              let app = try? await NSWorkspace.shared.open([file], withApplicationAt: url, configuration: .init())
        else { return SpikeLog.write("TextEdit did not open") }
        func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            var result: CFTypeRef?
            AXUIElementCopyAttributeValue(element, name as CFString, &result)
            return result
        }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        var window: AXUIElement?
        _ = await waitUntil(5) {
            window = (value(element, kAXWindowsAttribute) as? [AXUIElement])?
                .first { (value($0, kAXTitleAttribute) as? String)?.contains("Touch Spike") == true }
            return window != nil
        }
        guard let window else { return SpikeLog.write("no TextEdit window found (Accessibility)") }
        let bounds = CGDisplayBounds(display.id)
        var origin = CGPoint(x: bounds.minX + 200, y: bounds.minY + 150)
        AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &origin)!)
        await pause(1)
        func closeFrame() -> CGRect {
            var rect = CGRect.null
            if let close = value(window, kAXCloseButtonAttribute),
               let frame = value(close as! AXUIElement, "AXFrame") { AXValueGetValue(frame as! AXValue, .cgRect, &rect) }
            return rect
        }
        let before = closeFrame()
        SpikeLog.write("TextEdit close button before: \(before)")
        guard bounds.contains(before) else { return SpikeLog.write("the TextEdit window is not on the display") }
        // Accessibility counts from the top of the main display, AppKit from its bottom.
        let point = NSPoint(x: before.midX, y: NSScreen.screens[0].frame.maxY - before.midY)
        Survey.log("TextEdit before", display: display.id)
        SpikeLog.write("hold: TextEdit")
        touch.send([contact(0, point)])
        await pause(1.5)
        Survey.log("TextEdit held", display: display.id)
        await pause(1.5)
        SpikeLog.write("TextEdit close button held: \(closeFrame())")
        await liftAway(from: point, touch)
        if wasRunning, let close = value(window, kAXCloseButtonAttribute) {
            AXUIElementPerformAction(close as! AXUIElement, kAXPressAction as CFString)
        } else {
            app.terminate()
        }
    }
}

/// Keeps the device for 30 seconds and taps again after each change of the display.
@MainActor
func hold(_ first: Spike, uuid: String) async {
    let display = first.display
    var spike = first
    var frame = first.screen.frame
    SpikeLog.write("rotate the device now; 30 seconds")
    let end = Date().addingTimeInterval(30)
    while Date() < end {
        await pause(0.25)
        guard let changed = display.screen?.frame, changed != frame else { continue }
        await pause(1.5) // let the arrangement settle
        guard let screen = display.screen else { continue }
        frame = screen.frame
        SpikeLog.write("display changed: \(frame), UUID \(display.uuid == uuid ? "the same" : display.uuid ?? "none"), "
            + "touch: \(display.touchText)")
        spike.test.window.close()
        spike = Spike(display: display, screen: screen, test: TestWindow(on: screen), touch: first.touch)
        await pause(0.5)
        Seen.reset()
        await spike.tap(spike.test.buttonCenter)
        SpikeLog.write("tap after the change: \(Seen.presses == 1 && Seen.mouseDowns == 0 ? "PASS" : "FAIL") (\(Seen.summary))")
    }
    spike.test.window.close()
}

/// Makes and removes the device five times on a display that stays.
@MainActor
func cycle(_ display: SpikeDisplay, uuid: String, _ log: DigitizerLog) async {
    for round in 1...5 {
        log.reset()
        guard let touch = TouchScreen(displayUUID: uuid) else { return SpikeLog.write("round \(round): FAIL, no device") }
        let attached = await waitUntil(5) { log.attached(to: uuid) }
        await pause(1)
        SpikeLog.write("round \(round): \(attached ? "PASS" : "FAIL"), touch: \(display.touchText)")
        touch.close()
        await pause(1)
    }
}

@MainActor
func start() async {
    SpikeLog.write("\(mode), macOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
    let allowed = CGPreflightPostEventAccess()
    SpikeLog.write("permission: \(allowed)")
    if mode == "--permission" { exit(allowed ? 0 : 3) }
    let needsTouch = mode != "--control"
    if needsTouch && !allowed {
        SpikeLog.write("stopped: add this app under System & App Protection Override, then open it again")
        exit(3)
    }
    let chosen = arguments.firstIndex(of: "--display").flatMap { arguments.dropFirst($0 + 1).first }
    if arguments.contains("--display"), chosen.flatMap(UInt32.init) == nil { exit(64) }
    guard let display = SpikeDisplay(existing: chosen.flatMap(UInt32.init)) else {
        SpikeLog.write("stopped: no display")
        exit(4)
    }
    _ = await waitUntil(5) { display.screen != nil }
    await pause(1)
    guard let screen = display.screen, let uuid = display.uuid, CGDisplayIsInMirrorSet(display.id) == 0 else {
        SpikeLog.write("stopped: the display is not online on its own")
        exit(4)
    }
    SpikeLog.write("display \(display.id), \(screen.frame), UUID \(uuid)")
    var spike = Spike(display: display, screen: screen, test: TestWindow(on: screen), touch: nil)
    await pause(0.5)
    SpikeLog.write("window on the display: \(spike.test.window.screen == screen)")

    if needsTouch {
        guard let log = try? DigitizerLog() else { exit(4) }
        await pause(2) // the stream has to be listening before the device exists
        SpikeLog.write("touch before the device: \(display.touchText)")
        if mode == "--cycle" {
            await cycle(display, uuid: uuid, log)
            log.stop()
            spike.test.window.close()
            display.release()
            await pause(1)
            SpikeLog.write("finished")
            exit(0)
        }
        SpikeLog.write("creating the touch screen")
        guard let touch = TouchScreen(displayUUID: uuid) else {
            SpikeLog.write("stopped: macOS made no device")
            log.stop()
            exit(5)
        }
        spike.touch = touch
        let attached = await waitUntil(5) { log.attached(to: uuid) }
        SpikeLog.write("check 1: \(attached ? "PASS" : "FAIL")")
        await pause(1) // macOS ignores the first moments of a new device
        SpikeLog.write("touch with the device: \(display.touchText)")
        if mode == "--hold" { await hold(spike, uuid: uuid) }
        if mode == "--run" { await spike.checks() }
        touch.close()
        await pause(1)
        SpikeLog.write("touch after the device: \(display.touchText)")
        log.stop()
    } else {
        await spike.checks()
    }
    spike.test.window.close()
    display.release()
    await pause(1)
    SpikeLog.write("finished")
    exit(0)
}

let app = SpikeApplication.shared
app.setActivationPolicy(.regular)
Task { @MainActor in await start() }
app.run()
