import Foundation

@MainActor
protocol SoundOutput {
    /// Stops what plays, and starts this file. Returns its length, or nil if it stays silent.
    func play(_ file: String) -> TimeInterval?
}

/// For the build under UI tests, which also starts new copies of itself.
struct SilentOutput: SoundOutput {
    static func isUsed(by bundleID: String?) -> Bool { bundleID?.hasSuffix(".uitest") == true }

    func play(_ file: String) -> TimeInterval? { nil }
}

/// One sound at a time. The rules say what to play, and this says whether there is room for it.
@MainActor
final class SoundPlayer {
    private let mode: AppMode, output: SoundOutput
    private let isOn: () -> Bool, now: () -> TimeInterval
    private var playing: (cue: SoundCue, until: TimeInterval)?
    private var lastCrossing = -TimeInterval.infinity

    init(_ mode: AppMode, output: SoundOutput, isOn: @escaping () -> Bool, now: @escaping () -> TimeInterval) {
        (self.mode, self.output, self.isOn, self.now) = (mode, output, isOn, now)
    }

    /// How long the current sound still takes. VoiceOver and quitting wait for it.
    var remaining: TimeInterval { max(0, (playing?.until ?? 0) - now()) }

    func play(_ cue: SoundCue) {
        guard isOn() else { return }
        if playing?.cue.isError == true, remaining > 0 { return }
        if cue.isCrossing {
            guard now() - lastCrossing >= SoundTime.betweenCrossings else { return }
            lastCrossing = now()
        }
        playing = output.play(cue.file(for: mode)).map { (cue, now() + $0) }
    }
}
