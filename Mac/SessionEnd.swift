/// Why a session ended. Only the engine knows: on the list of devices every end looks the same.
enum SessionEnd {
    /// The person disconnected it, here or in the system's own menu.
    case asked
    /// The receiver app was quit.
    case closed
    /// The app stopped trying, the cable was pulled, or the capture was refused.
    case gone
    /// A new mode or quality. The session comes back.
    case restart
    /// The person tries a failed device again.
    case retried
    /// The receiver sleeps, and a waiting session takes over.
    case asleep
    /// Another connection to the same device takes over.
    case replaced

    /// What the receiver is told. Nil says nothing.
    var ending: SessionEnding? {
        switch self {
        case .asked: .ended
        case .restart: .restart
        case .closed, .gone, .retried, .asleep, .replaced: nil
        }
    }
}
