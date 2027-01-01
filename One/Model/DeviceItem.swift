enum DeviceKind { case mac, ipad, iphone, android, pc }
enum DeviceLink {
    case cable, usb, wifi

    var words: String {
        switch self {
        case .cable: "on the cable"
        case .usb: "on usb"
        case .wifi: "on wifi"
        }
    }
}

struct DeviceItem: Identifiable, Equatable {
    let id: String
    var name: String
    var kind: DeviceKind
    var link: DeviceLink
    var state: TransmitterState
    var size: DisplaySize = .default
    var trouble: TroubleKind?
    /// Where its display is arranged. Nil until it has connected once.
    var side: DisplayArrangement.Side?
    /// What the chosen size looks like, such as "1512 × 950".
    var looksLike: String?

    /// What its options say about its state. An Android device on usb gets more time to come back.
    var says: String? {
        state.says(name, link: link, grace: kind == .android && link == .usb ? 20 : 10, trouble: trouble)
    }
}

extension Array where Element == DeviceItem {
    static var fixtures: [DeviceItem] {
        [DeviceItem(id: "mac", name: "Spare Mac", kind: .mac, link: .cable, state: .extending),
         DeviceItem(id: "ipad", name: "Studio iPad", kind: .ipad, link: .usb, state: .starting),
         DeviceItem(id: "iphone", name: "iPhone", kind: .iphone, link: .wifi, state: .failed),
         DeviceItem(id: "pc", name: "Desk PC", kind: .pc, link: .wifi, state: .ready)]
    }
}
