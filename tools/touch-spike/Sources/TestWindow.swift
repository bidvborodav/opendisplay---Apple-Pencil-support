import AppKit

/// Counts what reached the app, so a check can tell a touch from a mouse.
@MainActor
enum Seen {
    static var directTouches = 0
    static var otherTouches = 0
    static var mouseDowns = 0
    static var presses = 0
    static var pinches = 0

    static func reset() { (directTouches, otherTouches, mouseDowns, presses, pinches) = (0, 0, 0, 0, 0) }
    static var summary: String {
        "direct touches \(directTouches), other touches \(otherTouches), mouse downs \(mouseDowns), "
            + "button presses \(presses), pinch changes \(pinches)"
    }
}

final class SpikeApplication: NSApplication {
    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            Seen.mouseDowns += 1
            fallthrough
        case .leftMouseUp, .leftMouseDragged, .directTouch, .gesture, .magnify, .scrollWheel, .pressure:
            SpikeLog.write("event type \(event.type.rawValue) at \(event.locationInWindow)")
        default: break
        }
        super.sendEvent(event)
    }
}

/// Never recognizes anything; it only notes what recognizers are given.
final class ProbeRecognizer: NSGestureRecognizer {
    private func note(_ event: NSEvent, _ phase: String) {
        for touch in event.touches(matching: .any, in: view) {
            if touch.type == .direct { Seen.directTouches += 1 } else { Seen.otherTouches += 1 }
            SpikeLog.write("recognizer: touch \(phase), \(touch.type == .direct ? "direct" : "indirect"), "
                + "event type \(event.type.rawValue), at \(touch.location(in: view))")
        }
    }
    override func touchesBegan(with event: NSEvent) { note(event, "began") }
    override func touchesEnded(with event: NSEvent) { note(event, "ended"); state = .failed }
    override func touchesCancelled(with event: NSEvent) { note(event, "cancelled"); state = .failed }
    override func mouseDown(with event: NSEvent) { SpikeLog.write("recognizer: mouse down") }
    override func mouseUp(with event: NSEvent) { state = .failed }
}

@MainActor
final class TestWindow: NSObject {
    let window: NSWindow
    private let pad = NSBox()
    private let button = NSButton()

    init(on screen: NSScreen) {
        let frame = screen.visibleFrame.insetBy(dx: 80, dy: 60)
        window = NSWindow(contentRect: frame, styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        super.init()
        window.title = "OpenDisplay Touch Spike"
        window.isReleasedWhenClosed = false
        let content = window.contentView!
        button.title = "Press"
        button.bezelStyle = .rounded
        button.controlSize = .extraLarge
        button.target = self
        button.action = #selector(pressed)
        button.frame = NSRect(x: 60, y: content.bounds.midY - 30, width: 200, height: 60)
        pad.titlePosition = .noTitle
        pad.boxType = .custom
        pad.fillColor = .controlAccentColor.withAlphaComponent(0.2)
        pad.frame = NSRect(x: 320, y: 60, width: content.bounds.width - 380, height: content.bounds.height - 120)
        pad.addGestureRecognizer(ProbeRecognizer(target: nil, action: nil))
        pad.addGestureRecognizer(NSMagnificationGestureRecognizer(target: self, action: #selector(pinched)))
        content.addSubview(button)
        content.addSubview(pad)
        window.setFrame(frame, display: true)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    @objc private func pressed() {
        Seen.presses += 1
        SpikeLog.write("button pressed, current event type \(NSApp.currentEvent.map { "\($0.type.rawValue)" } ?? "none")")
    }

    @objc private func pinched(_ recognizer: NSMagnificationGestureRecognizer) {
        Seen.pinches += 1
        SpikeLog.write("pinch: state \(recognizer.state.rawValue), magnification \(recognizer.magnification)")
    }

    private func center(_ view: NSView) -> NSPoint {
        window.convertPoint(toScreen: view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil))
    }
    var buttonCenter: NSPoint { center(button) }
    var padCenter: NSPoint { center(pad) }
    var closeCenter: NSPoint { center(window.standardWindowButton(.closeButton)!) }

    func logCloseButton(_ moment: String) {
        guard let close = window.standardWindowButton(.closeButton) else { return }
        SpikeLog.write("close button \(moment): frame \(close.frame), "
            + "drawn \(close.layer?.presentation()?.frame.debugDescription ?? "no layer")")
    }

    func picture(_ name: String) {
        guard let frame = window.contentView?.superview,
              let bitmap = frame.bitmapImageRepForCachingDisplay(in: frame.bounds) else { return }
        frame.cacheDisplay(in: frame.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?
            .write(to: SpikeLog.folder.appendingPathComponent("\(name).png"))
    }
}
