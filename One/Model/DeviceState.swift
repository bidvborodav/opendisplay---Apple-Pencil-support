/// Why, where the state alone says too little. The last two belong to `denied`.
enum TroubleKind { case locked, appNotOpened, reopen, notRecognised }

/// The eight marks drawn beside a state word.
enum StateMarkKind { case none, ready, busy, live, asleep, failed, check, lock }

/// Case order is the manual's code order. Add new cases at the end.
enum TransmitterState: CaseIterable {
    case idle, ready, starting, extending, mirroring, asleep
    case failed, sharing, lost, silent, denied, recovering, checkDevice

    var code: String { "t\(Self.allCases.firstIndex(of: self)!)" }
    var isLive: Bool { [.extending, .mirroring, .sharing, .silent].contains(self) }

    var word: String {
        switch self {
        case .idle: "idle"
        case .ready: "ready"
        case .starting: "starting"
        case .extending: "extending"
        case .mirroring: "mirroring"
        case .asleep: "asleep"
        case .failed: "failed"
        case .sharing: "controlled"
        case .lost: "reconnecting"
        case .silent: "not answering"
        case .denied: "needs permission"
        case .recovering: "recovering"
        case .checkDevice: "check device"
        }
    }

    func word(_ trouble: TroubleKind?) -> String { trouble == .reopen ? "reopen needed" : word }

    /// What the device itself shows: a missing permission belongs to this mac.
    var onDevice: TransmitterState { self == .denied ? .ready : self }

    var mark: StateMarkKind {
        switch self {
        case .idle: .none
        case .ready: .ready
        case .starting, .lost, .recovering: .busy
        case .extending, .mirroring, .sharing: .live
        case .asleep, .silent: .asleep
        case .failed: .failed
        case .denied: .lock
        case .checkDevice: .check
        }
    }

    /// What the strip on page 1 says. Only a state that needs the person has a sentence.
    func strip(_ name: String, trouble: TroubleKind? = nil) -> StripLine? {
        switch self {
        case .denied where trouble == .reopen: StripLine(.again, "screen recording is allowed. reopen OpenDisplay to use it.")
        case .denied where trouble == .notRecognised: StripLine(.lock, "macOS lists an old copy of OpenDisplay. press here to fix it.")
        case .denied: StripLine(.lock, "screen recording is off. press \(name), then allow it.")
        case .failed: StripLine(.bad, "\(name) did not connect. press here to fix it.")
        case .checkDevice where trouble == .locked: StripLine(.lock, "unlock \(name). the picture starts by itself.")
        case .checkDevice: StripLine(.pad, "open OpenDisplay on \(name). the picture starts by itself.")
        case .silent: StripLine(.mac, "bring OpenDisplay to the front on \(name).")
        case .sharing: StripLine(.keys, "press ⌃⌥⌘ esc to take your mouse and keyboard back.")
        default: nil
        }
    }

    /// What the options of the device say. `grace` is the time to reconnect: 10 s, 20 s for Android over USB.
    func says(_ name: String, link: DeviceLink = .cable, grace: Int = 10, trouble: TroubleKind? = nil) -> String? {
        switch self {
        case .starting: "building a display. this takes a moment."
        case .mirroring: "it copies this mac. display size works in extend mode."
        case .asleep: "the picture returns when it wakes."
        case .failed where trouble == .appNotOpened:
            "OpenDisplay did not open. install it on \(name). if \(name) asks about a usb accessory, allow it."
        case .failed where link == .wifi: "the connection did not start. check that both are on the same wifi, then try again."
        case .failed: "the connection did not start. check the cable, then try again."
        case .lost: "the connection dropped. OpenDisplay tries again for \(grace) seconds."
        case .silent: "bring OpenDisplay to the front there. your windows stay where they are."
        case .recovering: "the picture stopped. OpenDisplay is starting it again."
        case .checkDevice: strip(name, trouble: trouble)?.text
        default: nil
        }
    }
}

/// One sentence over the tabs, with its pictogram.
struct StripLine: Equatable {
    enum Picture { case mac, pad, lock, bad, keys, again }
    let picture: Picture, text: String

    init(_ picture: Picture, _ text: String) { (self.picture, self.text) = (picture, text) }
}

enum ReceiverState: CaseIterable {
    case waiting, receiving, hidden, shared, restarting, update

    var code: String { "r\(Self.allCases.firstIndex(of: self)!)" }

    var word: String {
        switch self {
        case .waiting: "waiting"
        case .receiving: "receiving"
        case .hidden: "window closed"
        case .shared: "controlled"
        case .restarting: "restarting"
        case .update: "update needed"
        }
    }

    var mark: StateMarkKind {
        switch self {
        case .waiting: .ready
        case .receiving, .shared: .live
        case .hidden, .restarting: .busy
        case .update: .failed
        }
    }

    /// A picture arrives, in sight or not.
    var hasPicture: Bool { [.receiving, .hidden, .shared].contains(self) }

    /// `me`: how the other mac lists this one.
    func strip(_ me: String, otherIsOld: Bool = false) -> StripLine? {
        switch self {
        case .waiting: StripLine(.mac, "this mac is called \(me). press it on the other mac.")
        case .update where otherIsOld: StripLine(.again, "update OpenDisplay on the other mac.")
        case .update: StripLine(.again, "update OpenDisplay on this mac.")
        default: nil
        }
    }

    /// For VoiceOver: the state, and what the drawing shows or the strip says about it.
    func spoken(_ me: String, otherIsOld: Bool = false) -> String {
        let more: String? = switch self {
        case .hidden: "the picture still arrives. press this mac to see it."
        case .shared: "the other mac's mouse and keyboard are working here."
        default: strip(me, otherIsOld: otherIsOld)?.text
        }
        return ["\(word).", more].compactMap { $0 }.joined(separator: " ")
    }
}
