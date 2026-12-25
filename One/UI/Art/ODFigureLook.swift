import CoreGraphics

/// What the main figure shows in each state.
struct ODFigureLook: Equatable {
    enum Screen { case absent, empty, hatched, picture, closed }
    enum Link { case open, busy, bad, solid }
    /// Where the sample window is: on the transmitter, over both screens, the
    /// same on both, or in a window on the receiver's own desktop.
    enum Window { case home, across, mirrored, inset }

    private(set) var left = Screen.picture
    private(set) var right = Screen.empty
    private(set) var link: Link?
    private(set) var window = Window.home
    private(set) var isLive = false
    /// The transmitter's pointer works on the receiver.
    private(set) var sharesInput = false

    init(_ state: TransmitterState, kind: DeviceKind = .mac, windowed: Bool = false) {
        isLive = state.isLive
        sharesInput = state == .sharing
        window = !isLive ? .home : state == .mirroring ? .mirrored : .across
        switch state {
        case .idle: right = .absent
        case .ready, .checkDevice: link = .open
        case .starting, .lost: (right, link) = (.hatched, .busy)
        case .extending, .mirroring, .sharing: (right, link) = (.picture, .solid)
        case .asleep: (right, link) = (.closed, .open)
        case .failed: (right, link) = (.hatched, .bad)
        case .silent: (right, link) = (.picture, .open)
        case .denied: (left, link) = (.hatched, .open)
        case .recovering: (left, link) = (.hatched, .busy)
        }
        inset(kind == .mac && (sharesInput || windowed))
    }

    /// `otherIsOld`: the other mac is the one to update.
    init(_ state: ReceiverState, windowed: Bool = false, otherIsOld: Bool = false) {
        isLive = [.receiving, .hidden, .shared].contains(state)
        sharesInput = state == .shared
        window = isLive ? .across : .home
        left = isLive ? .picture : .absent
        switch state {
        case .waiting: link = .open
        case .receiving, .shared: (right, link) = (.picture, .solid)
        case .hidden: link = .solid
        case .restarting: (right, link) = (.hatched, .busy)
        case .update where otherIsOld: (left, right, link) = (.hatched, .empty, .bad)
        case .update: (right, link) = (.hatched, .bad)
        }
        inset(sharesInput || windowed)
    }

    private mutating func inset(_ wanted: Bool) {
        if wanted && isLive { (right, window) = (.empty, .inset) }
    }

    /// The dashes run from the transmitter to the receiver. `distance` is what
    /// they cover in 0.8 s: a whole number of dashes, or they would jump.
    static func dashPhase(at seconds: Double, runs: Bool, distance: CGFloat = 16) -> CGFloat {
        runs ? distance * (1 - (seconds / 0.8).truncatingRemainder(dividingBy: 1)) : 0
    }
}
