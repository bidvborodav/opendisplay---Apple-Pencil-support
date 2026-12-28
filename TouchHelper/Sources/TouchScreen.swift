import Foundation
import IOKit.hid
import IOKit.hidsystem

/// A virtual touch screen that macOS binds to one display.
final class TouchScreen {
    private let device: IOHIDUserDevice
    private let cancelled = DispatchSemaphore(value: 0)
    private var places = TouchPlaces()

    /// `displayUUID` has passed `TouchReport.checkedUUID`.
    init?(displayUUID: String) {
        let properties: [String: Any] = [
            kIOHIDReportDescriptorKey: Data(TouchReport.descriptor),
            kIOHIDTransportKey: "Virtual",
            kIOHIDProductKey: "OpenDisplay Touch",
            kIOHIDManufacturerKey: "OpenDisplay",
            kIOHIDVendorIDKey: 0,
            kIOHIDProductIDKey: 0,
            kIOHIDPrimaryUsagePageKey: 0x0D,
            kIOHIDPrimaryUsageKey: 0x04,
            "displayUUID": displayUUID, // undocumented; must be a string
        ]
        guard let device = IOHIDUserDeviceCreateWithProperties(kCFAllocatorDefault, properties as CFDictionary, 0)
        else { return nil }
        self.device = device
        IOHIDUserDeviceSetDispatchQueue(device, DispatchQueue(label: "touch screen"))
        let cancelled = cancelled
        IOHIDUserDeviceSetCancelHandler(device) { cancelled.signal() }
        IOHIDUserDeviceRegisterGetReportBlock(device) { type, id, report, length in
            guard type == kIOHIDReportTypeFeature, id == UInt32(TouchReport.featureID), length.pointee >= 2
            else { return kIOReturnUnsupported }
            report[0] = TouchReport.featureID
            report[1] = UInt8(TouchReport.maxContacts)
            length.pointee = 2
            return kIOReturnSuccess
        }
        IOHIDUserDeviceActivate(device)
    }

    /// Send every finger that is down; one that is missing since the last call is lifted.
    @discardableResult
    func send(_ fingers: [TouchFinger]) -> Bool {
        let report = TouchReport.pack(places.update(fingers))
        return IOHIDUserDeviceHandleReportWithTimeStamp(device, mach_absolute_time(), report, report.count) == kIOReturnSuccess
    }

    /// Lift all fingers and wait until the device is gone.
    func close() {
        send([])
        IOHIDUserDeviceCancel(device)
        _ = cancelled.wait(timeout: .now() + 1)
    }
}
