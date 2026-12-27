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

    var closeSize: CGSize { window.standardWindowButton(.closeButton)!.frame.size }

    func logCloseButton(_ moment: String) {
        guard let close = window.standardWindowButton(.closeButton) else { return }
        SpikeLog.write("close button \(moment): frame \(close.frame), "
            + "drawn \(close.layer?.presentation()?.frame.debugDescription ?? "no layer")")
    }
}

/// What is on the display besides the views we made: macOS may draw enlarged
/// controls in a window or a layer of its own.
@MainActor
enum Survey {
    static func log(_ moment: String, display: CGDirectDisplayID) {
        let bounds = CGDisplayBounds(display)
        let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        for info in list {
            guard let dictionary = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: dictionary), rect.intersects(bounds) else { continue }
            SpikeLog.write("\(moment): window \(info[kCGWindowNumber as String] ?? 0) of "
                + "\(info[kCGWindowOwnerName as String] ?? "?"), level \(info[kCGWindowLayer as String] ?? 0), "
                + "\(rect.offsetBy(dx: -bounds.minX, dy: -bounds.minY))")
        }
        for window in NSApp.windows where window.isVisible {
            guard let root = window.contentView?.superview else { continue }
            SpikeLog.write("\(moment): own window \(window.windowNumber) \(type(of: window)) \(window.frame)")
            views(root, moment)
            if let layer = root.layer { layers(layer, moment) }
            picture(root, "\(moment)-\(window.windowNumber)")
        }
    }

    private static func url(_ name: String) -> URL {
        SpikeLog.folder.appendingPathComponent("\(SpikeLog.stamp)-\(name.replacingOccurrences(of: " ", with: "-")).png")
    }

    /// The close button that macOS draws in its own window under a held finger.
    static var enlargedCloseButton: CGSize? {
        func find(_ view: NSView) -> NSView? {
            String(describing: type(of: view)) == "_NSThemeCloseWidget" ? view
                : view.subviews.lazy.compactMap(find).first
        }
        return NSApp.windows.first { String(describing: type(of: $0)) == "NSStopLightControlWindow" && $0.isVisible }?
            .contentView?.superview.flatMap(find)?.frame.size
    }

    private static func views(_ view: NSView, _ moment: String) {
        let name = String(describing: type(of: view))
        if view is NSButton || ["Widget", "Touch", "Portal", "Titlebar"].contains(where: name.contains) {
            SpikeLog.write("\(moment): view \(name), in window \(view.convert(view.bounds, to: nil)), "
                + "hidden \(view.isHidden), alpha \(view.alphaValue)")
        }
        view.subviews.forEach { views($0, moment) }
    }

    private static func layers(_ layer: CALayer, _ moment: String) {
        let shown = layer.presentation() ?? layer
        let name = String(describing: type(of: layer))
        if name.contains("Portal") || !CATransform3DIsIdentity(shown.transform) || shown.opacity < 1 {
            SpikeLog.write("\(moment): layer \(name) \(layer.name ?? ""), \(shown.frame), "
                + "scale \(shown.transform.m11), opacity \(shown.opacity)")
        }
        layer.sublayers?.forEach { layers($0, moment) }
    }

    private static func picture(_ view: NSView, _ name: String) {
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: url(name))
    }
}
