import AVFoundation
import XCTest

/// The files in One/Sounds against the score. `node tools/sounds/render.mjs --check` compares every sample.
final class SoundFilesTests: XCTestCase {
    private enum Place { case left, middle, right }
    private struct Half {
        let file: String
        /// Milliseconds, with the wait before the half.
        let length: Double
        /// The peak of the whole sound in dBFS, before the notes get their places.
        let level: Double
        let from: Place, to: Place
    }

    private let score = [
        Half(file: "near-tx", length: 150, level: -20, from: .right, to: .right),
        Half(file: "connect-tx", length: 120, level: -18, from: .left, to: .left),
        Half(file: "live-tx", length: 700, level: -14, from: .left, to: .left),
        Half(file: "live-rx", length: 950, level: -14, from: .middle, to: .right),
        Half(file: "asleep-tx", length: 660, level: -20, from: .right, to: .middle),
        Half(file: "dropped-tx", length: 260, level: -16, from: .middle, to: .middle),
        Half(file: "failed-tx", length: 450, level: -14, from: .left, to: .middle),
        Half(file: "cross-rx", length: 135, level: -26, from: .middle, to: .right),
        Half(file: "cross-back-tx", length: 135, level: -26, from: .middle, to: .left),
        Half(file: "disconnect-rx", length: 790, level: -16, from: .right, to: .middle),
        Half(file: "disconnect-tx", length: 910, level: -16, from: .left, to: .left),
        Half(file: "lost-tx", length: 600, level: -14, from: .middle, to: .middle),
    ]
    private let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("One/Sounds")

    func testEveryHalfHasItsLengthLevelAndPlaces() throws {
        for half in score {
            let (left, right) = try samples(half.file)
            XCTAssertEqual(Double(left.count) / 48, half.length, accuracy: 1, half.file)
            let peak = try XCTUnwrap((left + right).map(abs).max())
            XCTAssertLessThanOrEqual(20 * log10(Double(peak)), half.level + 0.1, half.file)
            // Placed in the middle a note is 3 dB lower on each side, and a half can be the softer one.
            XCTAssertGreaterThan(20 * log10(Double(peak)), half.level - 7.1, half.file)
            let start = try XCTUnwrap(zip(left, right).map { abs($0) + abs($1) }.firstIndex { $0 > 0.001 })
            let edge = 48 * 40
            XCTAssertEqual(place(left[start..<start + edge], right[start..<start + edge]), half.from, half.file)
            XCTAssertEqual(place(left.suffix(edge), right.suffix(edge)), half.to, half.file)
        }
    }

    func testNoOtherFiles() throws {
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted(),
                       score.map { $0.file + ".wav" }.sorted())
    }

    private func place(_ left: ArraySlice<Float>, _ right: ArraySlice<Float>) -> Place {
        let l = left.reduce(0) { $0 + $1 * $1 }, r = right.reduce(0) { $0 + $1 * $1 }
        return l > 2 * r ? .left : r > 2 * l ? .right : .middle
    }

    private func samples(_ name: String) throws -> (left: [Float], right: [Float]) {
        let file = try AVAudioFile(forReading: folder.appendingPathComponent(name + ".wav"))
        XCTAssertEqual(file.fileFormat.sampleRate, 48000)
        XCTAssertEqual(file.fileFormat.channelCount, 2)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                    frameCapacity: AVAudioFrameCount(file.length)))
        try file.read(into: buffer)
        let channels = try XCTUnwrap(buffer.floatChannelData), count = Int(buffer.frameLength)
        return (Array(UnsafeBufferPointer(start: channels[0], count: count)),
                Array(UnsafeBufferPointer(start: channels[1], count: count)))
    }
}
