import Foundation
import IOKit.hid
import IOKit.hidsystem

/// A virtual touch screen that macOS binds to one display.
final class TouchScreen {
    private let device: IOHIDUserDevice
    private let queue = DispatchQueue(label: "touch screen")
    private let cancelled = DispatchSemaphore(value: 0)
    private var down: [TouchReport.Contact] = []

    init?(displayUUID: String) {
        guard let uuid = TouchReport.checkedUUID(displayUUID) else { return nil }
        let properties: [String: Any] = [
            kIOHIDReportDescriptorKey: Data(TouchReport.descriptor),
            kIOHIDTransportKey: "Virtual",
            kIOHIDProductKey: "OpenDisplay Touch Spike",
            kIOHIDManufacturerKey: "OpenDisplay",
            kIOHIDVendorIDKey: 0,
            kIOHIDProductIDKey: 0,
            kIOHIDPrimaryUsagePageKey: 0x0D,
            kIOHIDPrimaryUsageKey: 0x04,
            "displayUUID": uuid, // undocumented; must be a string
        ]
        guard let device = IOHIDUserDeviceCreateWithProperties(kCFAllocatorDefault, properties as CFDictionary, 0)
        else { return nil }
        self.device = device
        IOHIDUserDeviceSetDispatchQueue(device, queue)
        let cancelled = cancelled
        IOHIDUserDeviceSetCancelHandler(device) { cancelled.signal() }
        IOHIDUserDeviceRegisterGetReportBlock(device) { type, id, report, length in
            SpikeLog.write("macOS asks for report \(id), type \(type.rawValue)")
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
    func send(_ contacts: [TouchReport.Contact]) {
        let lifted = down.filter { old in !contacts.contains { $0.id == old.id } }
            .map { TouchReport.Contact(id: $0.id, down: false, x: $0.x, y: $0.y) }
        down = contacts
        let report = TouchReport.pack(contacts + lifted)
        let result = IOHIDUserDeviceHandleReportWithTimeStamp(device, mach_absolute_time(), report, report.count)
        if result != kIOReturnSuccess { SpikeLog.write("report failed: \(String(result, radix: 16))") }
    }

    /// Lift all fingers and wait until the device is cancelled.
    func close() {
        send([])
        IOHIDUserDeviceCancel(device)
        let done = cancelled.wait(timeout: .now() + 2) == .success
        SpikeLog.write(done ? "touch screen closed" : "touch screen did not finish closing")
    }
}
