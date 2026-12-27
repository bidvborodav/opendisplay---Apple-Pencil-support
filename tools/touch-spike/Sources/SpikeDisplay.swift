import AppKit

/// The display under test: a new virtual one, or an existing one by its ID.
@MainActor
final class SpikeDisplay {
    let id: CGDirectDisplayID
    private var virtual: CGVirtualDisplay?

    init?(existing: CGDirectDisplayID?) {
        if let existing {
            guard CGDisplayIsOnline(existing) != 0 else { return nil }
            id = existing
            return
        }
        let descriptor = CGVirtualDisplayDescriptor()
        descriptor.setDispatchQueue(.main)
        descriptor.name = "Touch Spike"
        descriptor.maxPixelsWide = 2560
        descriptor.maxPixelsHigh = 1600
        descriptor.sizeInMillimeters = CGSize(width: 260, height: 162)
        // Its own identity, away from the displays that OpenDisplay makes.
        descriptor.vendorID = 0x5043
        descriptor.productID = 0x7453
        descriptor.serialNum = 0x5350
        let display = CGVirtualDisplay(descriptor: descriptor)
        let settings = CGVirtualDisplaySettings()
        settings.hiDPI = 1
        settings.modes = [CGVirtualDisplayMode(width: 1280, height: 800, refreshRate: 60)]
        guard display.apply(settings) else { return nil }
        virtual = display
        id = display.displayID
    }

    var screen: NSScreen? {
        NSScreen.screens.first {
            $0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID == id
        }
    }

    var uuid: String? {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }

    /// Whether macOS itself calls this display a touch screen.
    var touchText: String { screen.map { "\($0.touchCapabilities.contains(.multiTouch))" } ?? "no screen" }

    func release() { virtual = nil }
}
