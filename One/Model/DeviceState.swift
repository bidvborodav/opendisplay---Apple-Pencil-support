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
        case .silent: "silent"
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

    /// Nil when the drawing says it. `grace` is the reconnect window: 10 s, 20 s for Android over USB.
    func say(_ name: String, grace: Int = 10, trouble: TroubleKind? = nil) -> String? {
        switch trouble {
        case .locked: return "\(name) is locked. unlock it, and OpenDisplay tries again by itself."
        case .appNotOpened: return "OpenDisplay did not open on \(name). install it there, or allow the usb accessory. then press \(name) to retry."
        case .reopen: return "allowed. \(name) connects after this."
        case .notRecognised: return "macOS does not recognise this copy of OpenDisplay. press \(name) to open page 3."
        case nil: break
        }
        return switch self {
        case .idle: "no receiver in sight. open OpenDisplay on the other mac and choose receiver."
        case .ready: "\(name) is listening. press connect."
        case .starting: "building a display for \(name). this takes a moment."
        case .extending: "drag a window across."
        case .mirroring: nil
        case .asleep: "the display returns when it wakes."
        case .failed: "the connection did not start. press retry."
        case .sharing: "your mouse and keyboard are on \(name). press ⌃⌥⌘esc to take them back."
        case .lost: "the connection dropped. OpenDisplay tries again for \(grace) seconds."
        case .silent: "\(name) went quiet. bring its app to the front. your windows stay put."
        case .denied: "screen recording is off. press \(name) to turn it on."
        case .recovering: "the picture stopped. OpenDisplay is starting it again."
        case .checkDevice: "\(name) is plugged in. open OpenDisplay on it, and the picture starts by itself."
        }
    }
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

    /// For VoiceOver: the state, and what to do about it.
    func spoken(_ other: String, otherIsOld: Bool = false) -> String {
        ["\(word).", say(other, otherIsOld: otherIsOld)].compactMap { $0 }.joined(separator: " ")
    }

    /// Nil when the drawing says it.
    func say(_ other: String, otherIsOld: Bool = false) -> String? {
        switch self {
        case .waiting: "this mac is ready. press connect on the other mac."
        case .receiving: nil
        case .hidden: "the picture still arrives. press show window to see it."
        case .shared: "the other mac's mouse and keyboard are working here."
        case .restarting: "the listener stopped and is starting again by itself."
        case .update where otherIsOld: "update OpenDisplay on \(other)."
        case .update: "the two macs run versions that do not match."
        }
    }
}
