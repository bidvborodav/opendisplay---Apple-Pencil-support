extension DeviceKind {
    /// `hello` is what the device says it is, now or on an earlier connection.
    /// A receiver says nothing before that, so its cable or its name has to do.
    init(hello: String?, udid: String?, name: String) {
        if let hello = hello?.lowercased() {
            self = switch hello {
            case "mac": .mac
            case "ipad": .ipad
            case "iphone": .iphone
            case _ where hello.hasPrefix("android"): .android
            default: .pc
            }
            return
        }
        let name = name.lowercased()
        self = if let udid, AOA.serial(fromUDID: udid) != nil { .android }
        else if name.contains("iphone") { .iphone }
        else if udid != nil || name.contains("ipad") { .ipad }
        else { .mac }
    }
}

/// One id per device for as long as the app runs. The engine lists a device under another
/// id when its cable, its Bonjour record or its session changes.
struct DeviceIDs {
    private var known: [String: String] = [:]
    private var order: [String] = []

    /// `names`: everything the device is called now.
    mutating func id(for names: [String]) -> String {
        let id = names.lazy.compactMap { [known] in known[$0] }.first ?? names[0]
        for name in names { known[name] = id }
        if !order.contains(id) { order.append(id) }
        return id
    }

    func isOlder(_ a: String, than b: String) -> Bool {
        (order.firstIndex(of: a) ?? .max) < (order.firstIndex(of: b) ?? .max)
    }
}

/// The device a person pressed before the app had to open again. It gets one turn.
struct PressedDevice {
    /// Everything it was called then: its cable can change in between.
    private(set) var names: Set<String>

    /// True when `device` is the pressed one and has to connect now.
    mutating func takes(_ device: [String], hasSession: Bool) -> Bool {
        guard !names.isDisjoint(with: device) else { return false }
        names = []
        return !hasSession
    }
}

extension TransmitterState {
    /// There is a picture, or one on its way. A change of mode ends it.
    var holdsASession: Bool { ![.idle, .ready, .failed, .denied].contains(self) }
}
