import XCTest

/// A picture of every page and state, in light and dark, each with the place and size of its elements.
/// `tools/ui-catalogue.sh` runs it.
final class CatalogueUITests: XCTestCase {
    private let app = XCUIApplication(url: OneWindow.url)
    private var window: XCUIElement { app.windows["OpenDisplay"] }
    /// The names to collect, or only how they start, with commas between. "all" for every one.
    private let wanted = ProcessInfo.processInfo.environment["CATALOGUE"]?.split(separator: ",").map(String.init)
    /// "light" or "dark" for one of them.
    private let only = ProcessInfo.processInfo.environment["CATALOGUE_LOOK"] ?? ""

    private static let states = ["idle", "ready", "starting", "extending", "mirroring", "asleep", "failed", "sharing", "lost", "silent",
                                 "denied", "recovering", "checkDevice", "reopen", "not-recognised", "extending-wifi"]
    /// Left out: samples that change by themselves, and Wi-Fi or older macOS where only a line or a name differs.
    private static let samples = [
        "mode", "mode-receive-only", "mode-transmitter", "mode-transmitter-open", "mode-receiver", "mode-receiver-open",
        "mode-receiver-only-open", "mode-asking", "mode-asking-receiver", "mode-menu-bar",
        "connect-0", "connect-2", "connect-5", "connect-7", "connect", "connect-noapp", "connect-long-names", "connect-cables", "connect-waves",
        "connect-device", "connect-device-ipad", "connect-device-controls", "connect-device-many", "connect-device-failed", "connect-device-noapp",
        "connect-device-sharing", "connect-mac", "connect-mac-none", "connect-mac-ready", "connect-mac-wifi", "connect-mac-mirror", "connect-mac-many",
        "connect-mac-denied", "connect-mac-denied-many", "connect-mac-reopen", "connect-asking", "connect-asking-many", "connect-below", "connect-below-open", "connect-below-mac", "connect-below-beside", "connect-below-failed",
        "connect-1-ipad", "connect-1-iphone", "connect-1-android", "connect-1-pc",
    ] + states.map { "connect-1-\($0)" } + states.map { "connect-3-\($0)" }
        + ["ipad", "iphone", "android", "pc"].flatMap { ["others-\($0)", "others-\($0)-open"] } + [
        "permissions-27.3-missing", "permissions-27.3-next", "permissions-27.3-off", "permissions-27.3-relaunch", "permissions-27.3-allowed",
        "permissions-27.3-network", "permissions-27.3-tried", "permissions-27.3-not-recognised",
        "permissions-asking", "permissions-14-next", "permissions-26-next", "permissions-27.0-next",
        "app", "app-none", "app-dock", "app-background", "app-two", "app-two-macs", "app-many", "app-asking", "app-asking-two", "app-checking",
        "receive-waiting", "receive-waiting-wifi", "receive-receiving", "receive-receiving-wifi", "receive-hidden", "receive-shared",
        "receive-restarting", "receive-update", "receive-old-other", "receive-mac", "receive-mac-waiting", "receive-mac-update", "receiver-app",
        "share-off", "share-wifi", "share-missing", "share-steps", "share-tried", "share-on", "share-in-use", "share-asking",
        "gallery", "parts",
    ]

    override func tearDown() { app.terminate() }

    func testCatalogue() throws {
        try XCTSkipIf(wanted == nil, "run tools/ui-catalogue.sh")
        inLightAndDark { look, isRight in
            guard look != "light again", only.isEmpty || look == only else { return }
            for view in Self.samples where wants(view) {
                launch(["-appMode", "none", "-view", view])
                // An unknown name shows page 0.
                XCTAssertEqual(window.staticTexts["which mac is this?"].exists, ["mode", "mode-receive-only"].contains(view), "no view \(view)")
                XCTAssertTrue(isRight(pageBrightness()), "\(view) is not \(look)")
                take(view, look)
            }
            if wants("real-transmitter") { realPages("transmitter", ["1 connect", "2 permissions", "3 app"], look) }
            if wants("real-receiver") { realPages("receiver", ["1 receive", "2 app"], look) }
        }
    }

    // MARK: The real app

    private func realPages(_ mode: String, _ pages: [String], _ look: String) {
        launch(real(mode))
        for page in pages {
            window.buttons[page].clickCentre()
            take("real-\(mode)-\(page.replacingOccurrences(of: " ", with: "-"))", look)
        }
        guard mode == "transmitter" else { return }
        window.buttons[pages[0]].clickCentre()
        window.buttons["other devices"].click()
        take("real-transmitter-others", look)
    }

    private func real(_ mode: String) -> [String] {
        SenderWindow.testArguments + ["-testPort", "\(UInt16.random(in: 20_000..<49_000))", "-appMode", mode]
    }

    // MARK: Steps

    private func wants(_ name: String) -> Bool { wanted?.contains { $0 == "all" || name.hasPrefix($0) } == true }

    private func launch(_ arguments: [String]) {
        app.launchArguments = arguments
        app.launch()
        XCTAssertTrue(window.appears(within: 10), "no window: \(arguments)")
    }

    /// The page, and the rest of it in steps when it is taller than the window.
    private func take(_ name: String, _ look: String) {
        var last: CGFloat?
        for part in 1...20 {
            // A pointer over a row makes that row the active one.
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)).hover()
            Thread.sleep(forTimeInterval: 0.3)
            guard let tree = try? window.snapshot() else { return XCTFail("no elements: \(name)") }
            let end = Elements(tree).end
            if let last, let end, abs(end - last) < 2 { return }
            attach(window, tree, part == 1 ? name : "\(name)-part-\(part)", look)
            guard let end, end > Elements(tree).foot - tree.frame.minY else { return }
            last = end
            window.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -500)
        }
    }

    private func attach(_ element: XCUIElement, _ tree: XCUIElementSnapshot, _ name: String, _ look: String) {
        let picture = XCTAttachment(screenshot: element.screenshot())
        let places = XCTAttachment(data: Elements(tree).json(name, look), uniformTypeIdentifier: "public.json")
        for (attachment, kind) in [(picture, "png"), (places, "json")] {
            attachment.name = "\(name)@\(look)@\(kind)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    /// Of the strip at the top, at its left edge: a drawing has a ground of its own.
    private func pageBrightness() -> CGFloat {
        guard let image = NSBitmapImageRep(data: window.screenshot().pngRepresentation) else { return -1 }
        let scale = CGFloat(image.pixelsWide) / window.frame.width
        return image.colorAt(x: Int(6 * scale), y: Int(40 * scale))?.usingColorSpace(.sRGB)?.brightnessComponent ?? -1
    }
}

/// The elements of a window as a flat list. Points, from the window's top left corner.
private struct Elements {
    private let window: CGRect
    private var rows: [[String: Any]] = []
    /// Where the page's last element ends. Nil when nothing scrolls.
    private(set) var end: CGFloat?
    /// The top of the tabs, or the foot of the window.
    private(set) var foot: CGFloat

    init(_ tree: XCUIElementSnapshot) {
        window = tree.frame
        foot = window.maxY
        findTabs(in: tree)
        add(tree, parent: nil, page: nil)
    }

    func json(_ view: String, _ look: String) -> Data {
        let all: [String: Any] = ["view": view, "look": look, "unit": "pt", "window": ["w": window.width, "h": window.height], "elements": rows]
        return (try? JSONSerialization.data(withJSONObject: all, options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }

    private mutating func findTabs(in element: XCUIElementSnapshot) {
        if element.elementType == .group, element.label == "pages" { foot = element.frame.minY }
        element.children.forEach { findTabs(in: $0) }
    }

    /// `page`: the part of the window in which the scrolled page shows.
    private mutating func add(_ element: XCUIElementSnapshot, parent: Int?, page: CGRect?) {
        let frame = element.frame, id = rows.count
        if page != nil, !frame.isEmpty, element.elementType != .scrollBar { end = max(end ?? 0, frame.maxY - window.minY) }
        let seen = frame.intersection(page ?? window)
        var row: [String: Any] = ["id": id, "role": Self.name(element.elementType),
                                  "x": round(frame.minX - window.minX), "y": round(frame.minY - window.minY),
                                  "w": round(frame.width), "h": round(frame.height),
                                  "visible": seen.isEmpty ? "no" : seen.equalTo(frame) ? "yes" : "partly"]
        row["parent"] = parent
        if !element.label.isEmpty { row["label"] = element.label }
        if !element.title.isEmpty { row["title"] = element.title }
        if !element.identifier.isEmpty { row["identifier"] = element.identifier }
        if let value = element.value, !"\(value)".isEmpty { row["value"] = "\(value)" }
        if !element.isEnabled { row["enabled"] = false }
        if element.isSelected { row["selected"] = true }
        rows.append(row)
        var page = page
        if element.elementType == .scrollView {
            page = frame.intersection(CGRect(x: window.minX, y: window.minY, width: window.width, height: foot - window.minY))
        }
        element.children.forEach { add($0, parent: id, page: page) }
    }

    private func round(_ value: CGFloat) -> Double { (Double(value) * 10).rounded() / 10 }

    private static func name(_ type: XCUIElement.ElementType) -> String {
        switch type {
        case .window: "window"
        case .group: "group"
        case .button: "button"
        case .staticText: "text"
        case .image: "image"
        case .checkBox: "checkbox"
        case .radioButton: "radio button"
        case .radioGroup: "radio group"
        case .textField: "text field"
        case .scrollView: "scroll view"
        case .scrollBar: "scroll bar"
        case .toolbar: "toolbar"
        case .switch: "switch"
        case .link: "link"
        case .other: "other"
        case .dialog: "dialog"
        default: "type \(type.rawValue)"
        }
    }
}
