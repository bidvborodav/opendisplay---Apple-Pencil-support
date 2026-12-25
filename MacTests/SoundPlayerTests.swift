import XCTest

@MainActor
final class SoundPlayerTests: XCTestCase {
    private final class Tape: SoundOutput {
        var files: [String] = []
        func play(_ file: String) -> TimeInterval? {
            files.append(file)
            return 0.5
        }
    }

    private let tape = Tape()
    private var now: TimeInterval = 0
    private var isOn = true

    private func player(_ mode: AppMode = .transmitter) -> SoundPlayer {
        SoundPlayer(mode, output: tape, isOn: { self.isOn }, now: { self.now })
    }

    func testANewSoundReplacesTheOldOne() {
        let player = player()
        player.play(.connect)
        now = 0.1
        player.play(.live)
        XCTAssertEqual(tape.files, ["connect-tx", "live-tx"])
        XCTAssertEqual(player.remaining, 0.5, accuracy: 0.001)
    }

    func testAnErrorPlaysToItsEnd() {
        for error in SoundCue.allCases where error.isError {
            (now, tape.files) = (0, [])
            let player = player()
            player.play(error)
            now = 0.4
            player.play(.live)
            XCTAssertEqual(tape.files.count, 1, "\(error)")
            now = 0.6
            player.play(.live)
            XCTAssertEqual(tape.files.count, 2, "\(error)")
        }
    }

    func testCrossingsAreTwoSecondsApart() {
        let player = player()
        player.play(.cross)
        now = 1.9
        player.play(.crossBack)
        XCTAssertEqual(tape.files, ["cross-tx"])
        now = 2
        player.play(.crossBack)
        XCTAssertEqual(tape.files, ["cross-tx", "cross-back-tx"])
    }

    func testOffIsSilentAndNothingWaits() {
        isOn = false
        let player = player()
        player.play(.lost)
        XCTAssertEqual(tape.files, [])
        XCTAssertEqual(player.remaining, 0)
        isOn = true
        player.play(.live)
        XCTAssertEqual(tape.files, ["live-tx"])
    }

    func testNothingWaitsForASilentOutput() {
        let player = SoundPlayer(.transmitter, output: SilentOutput(), isOn: { true }, now: { self.now })
        player.play(.lost)
        XCTAssertEqual(player.remaining, 0)
        XCTAssertTrue(SilentOutput.isUsed(by: "com.peetzweg.opensidecar.mac.one.uitest"))
        XCTAssertFalse(SilentOutput.isUsed(by: "com.peetzweg.opensidecar.mac.one"))
        XCTAssertFalse(SilentOutput.isUsed(by: nil))
    }

    /// What each mac can play has a file.
    func testEverySoundHasItsFile() {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("One/Sounds")
        let transmitter = SoundCue.allCases.filter { $0 != .cross }.map { $0.file(for: .transmitter) }
        let receiver = [SoundCue.live, .disconnect, .cross, .failed].map { $0.file(for: .receiver) }
        XCTAssertEqual(receiver, ["live-rx", "disconnect-rx", "cross-rx", "failed-tx"])
        for file in transmitter + receiver {
            XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent(file + ".wav").path), file)
        }
    }
}
