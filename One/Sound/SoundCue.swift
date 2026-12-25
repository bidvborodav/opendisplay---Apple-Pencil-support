import Foundation

/// The moments that have a sound: chapter 4 of the manual. Case order is what goes first
/// when several devices change together.
enum SoundCue: String, CaseIterable {
    case lost, failed, dropped, disconnect, live, connect, asleep, cross
    case crossBack = "cross-back"
    case near

    /// Nothing replaces these.
    var isError: Bool { self == .lost || self == .failed }
    var isCrossing: Bool { self == .cross || self == .crossBack }

    /// The file in One/Sounds. Three sounds have a half of the receiver's own.
    func file(for mode: AppMode) -> String {
        let answers = mode == .receiver && [.live, .disconnect, .cross].contains(self)
        return "\(rawValue)-\(answers ? "rx" : "tx")"
    }
}

extension Sequence where Element == SoundCue {
    var loudest: SoundCue? { SoundCue.allCases.first(where: contains) }
}

enum SoundTime {
    /// A picture that returns within this time after a restart is the same session.
    static let restart: TimeInterval = 10
    /// The pointer can cross often.
    static let betweenCrossings: TimeInterval = 2
}
