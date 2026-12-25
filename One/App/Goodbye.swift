import Foundation

/// What the app still does before it quits.
@MainActor
enum Goodbye {
    /// A dead connection must not hold the app open.
    static let messageLimit: TimeInterval = 0.5
    static let soundLimit: TimeInterval = 1

    /// Calls `done` once, when the messages are out and the sound has ended, or their time is over.
    static func say(_ messages: [(@escaping () -> Void) -> Void], sound: TimeInterval, then done: @escaping () -> Void) {
        let all = DispatchGroup()
        for message in messages {
            all.enter()
            message { all.leave() }
        }
        let start = Date()
        var isOver = false
        let finish = {
            guard !isOver else { return }
            isOver = true
            let rest = min(sound, soundLimit) - Date().timeIntervalSince(start)
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0, rest), execute: done)
        }
        all.notify(queue: .main, execute: finish)
        DispatchQueue.main.asyncAfter(deadline: .now() + messageLimit, execute: finish)
    }
}
