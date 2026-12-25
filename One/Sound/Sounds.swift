import AVFoundation
import Combine
import SwiftUI

/// Plays each change once, on every page, like `Announcer`. A page must not do it: the window
/// and the menu bar can both show one.
@MainActor
enum Sounds {
    /// The switch on the app page. On at first.
    static let key = "sounds"
    /// "Play user interface sound effects" in System Settings. Missing means on.
    private static let interfaceKey = "com.apple.sound.uiaudio.enabled"

    private static var player: SoundPlayer?
    private static var watch: AnyCancellable?
    private static var transmitter = TransmitterSounds()

    /// VoiceOver speaks after the sound.
    static var remaining: TimeInterval { player?.remaining ?? 0 }

    static func start(_ mode: AppMode) {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [key: true, interfaceKey: true])
        let output: SoundOutput = SilentOutput.isUsed(by: Bundle.main.bundleIdentifier) ? SilentOutput() : FileOutput()
        let player = SoundPlayer(mode, output: output, isOn: { defaults.bool(forKey: key) && defaults.bool(forKey: interfaceKey) },
                                 now: { ProcessInfo.processInfo.systemUptime })
        self.player = player
        switch mode {
        case .transmitter:
            TransmitterModel.shared.onChange = { change in
                if let cue = transmitter.next(change, sheetIsOpen: sheetIsOpen, now: ProcessInfo.processInfo.systemUptime) { player.play(cue) }
            }
        case .receiver:
            var rules = ReceiverSounds()
            watch = ReceiverController.shared.$facts.sink {
                if let cue = rules.next($0, now: ProcessInfo.processInfo.systemUptime) { player.play(cue) }
            }
        }
    }

    /// The last sound of a transmitter that has a picture.
    static func quit() {
        if let cue = transmitter.quitting { player?.play(cue) }
    }

    /// The menu bar sheet has the keyboard for as long as it is open.
    private static var sheetIsOpen: Bool { MainWindow.isVisible || NSApp.keyWindow != nil }
}

/// The files in the app, at the normal volume.
@MainActor
final class FileOutput: SoundOutput {
    private var player: AVAudioPlayer?

    func play(_ file: String) -> TimeInterval? {
        player?.stop()
        player = Bundle.main.url(forResource: file, withExtension: "wav", subdirectory: "Sounds")
            .flatMap { try? AVAudioPlayer(contentsOf: $0) }
        guard let player, player.play() else {
            Log.info("sound \(file) did not play")
            return nil
        }
        return player.duration
    }
}
