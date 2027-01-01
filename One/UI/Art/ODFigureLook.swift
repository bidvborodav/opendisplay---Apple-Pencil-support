import CoreGraphics

/// What the receiver's drawing shows in each state.
struct ODFigureLook: Equatable {
    enum Screen { case absent, empty, hatched, picture, closed }
    enum Link { case open, busy, bad, solid }
    /// Where the sample window is: on the transmitter, over both screens, or in a window on the receiver's own desktop.
    enum Window { case home, across, inset }

    private(set) var left = Screen.picture
    private(set) var right = Screen.empty
    private(set) var link = Link.solid
    private(set) var window = Window.home
    /// The transmitter's pointer works on the receiver.
    private(set) var sharesInput = false

    /// `otherIsOld`: the other mac is the one to update.
    init(_ state: ReceiverState, windowed: Bool = false, otherIsOld: Bool = false) {
        sharesInput = state == .shared
        if state.hasPicture { window = .across } else { left = .absent }
        switch state {
        case .waiting: link = .open
        case .receiving, .shared: right = .picture
        case .hidden: break
        case .restarting: (right, link) = (.hatched, .busy)
        case .update where otherIsOld: (left, link) = (.hatched, .bad)
        case .update: (right, link) = (.hatched, .bad)
        }
        if state.hasPicture, sharesInput || windowed { (right, window) = (.empty, .inset) }
    }

    /// The dashes run from the transmitter to the receiver. `distance` is what
    /// they cover in 0.8 s: a whole number of dashes, or they would jump.
    static func dashPhase(at seconds: Double, runs: Bool, distance: CGFloat = 16) -> CGFloat {
        runs ? distance * (1 - (seconds / 0.8).truncatingRemainder(dividingBy: 1)) : 0
    }
}
