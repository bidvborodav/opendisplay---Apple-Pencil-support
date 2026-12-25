import AVFoundation
import XCTest

/// The files in One/Sounds against the score of the operating manual, chapter 4.
final class SoundFilesTests: XCTestCase {
    private struct Sound {
        let name: String
        /// The peak of the whole sound in dBFS, both halves together.
        let level: Double
        /// Milliseconds, with the wait before the half.
        let halves: [String: Double]
    }

    private let score = [
        Sound(name: "near", level: -20, halves: ["tx": 150]),
        Sound(name: "connect", level: -18, halves: ["tx": 120]),
        Sound(name: "live", level: -14, halves: ["tx": 700, "rx": 950]),
        Sound(name: "asleep", level: -20, halves: ["tx": 660]),
        Sound(name: "dropped", level: -16, halves: ["tx": 260]),
        Sound(name: "failed", level: -14, halves: ["tx": 450]),
        Sound(name: "cross", level: -26, halves: ["rx": 135]),
        Sound(name: "cross-back", level: -26, halves: ["tx": 135]),
        Sound(name: "disconnect", level: -16, halves: ["tx": 910, "rx": 790]),
        Sound(name: "lost", level: -14, halves: ["tx": 600]),
    ]
    private let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("One/Sounds")

    func testEveryHalfHasTheLengthAndPeakOfTheScore() throws {
        for sound in score {
            var mix: [Float] = []
            for (half, length) in sound.halves {
                let samples = try samples("\(sound.name)-\(half)")
                XCTAssertEqual(Double(samples.count) / 48, length, accuracy: 1, "\(sound.name)-\(half)")
                mix += Array(repeating: 0, count: max(0, samples.count - mix.count))
                for (i, y) in samples.enumerated() { mix[i] += y }
            }
            let peak = try XCTUnwrap(mix.map(abs).max())
            XCTAssertEqual(20 * log10(Double(peak)), sound.level, accuracy: 0.1, sound.name)
        }
    }

    func testNoOtherFiles() throws {
        let expected = score.flatMap { s in s.halves.keys.map { "\(s.name)-\($0).wav" } }
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted(), expected.sorted())
    }

    private func samples(_ name: String) throws -> [Float] {
        let file = try AVAudioFile(forReading: folder.appendingPathComponent(name + ".wav"))
        XCTAssertEqual(file.fileFormat.sampleRate, 48000)
        XCTAssertEqual(file.fileFormat.channelCount, 1)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                    frameCapacity: AVAudioFrameCount(file.length)))
        try file.read(into: buffer)
        return Array(UnsafeBufferPointer(start: try XCTUnwrap(buffer.floatChannelData)[0],
                                         count: Int(buffer.frameLength)))
    }
}
