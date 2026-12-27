import Foundation

/// Writes each line to disk at once: a crash of WindowServer must not lose it.
enum SpikeLog {
    static let folder = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Logs/OpenDisplay Touch Spike")
    private static let lock = NSLock()
    private static let start = Date()
    static let stamp: String = {
        let format = DateFormatter()
        format.dateFormat = "yyyy-MM-dd-HHmmss"
        return format.string(from: start)
    }()
    private static let file: FileHandle? = {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("\(stamp).log")
        FileManager.default.createFile(atPath: url.path, contents: nil)
        return try? FileHandle(forWritingTo: url)
    }()

    static func write(_ line: String) {
        lock.withLock {
            let text = String(format: "%7.3f  ", Date().timeIntervalSince(start)) + line + "\n"
            file?.write(Data(text.utf8))
            try? file?.synchronize()
            print(text, terminator: "")
        }
    }
}

/// macOS's own messages about digitizers, copied into the log.
final class DigitizerLog {
    private let process = Process()
    private let pipe = Pipe()
    private let lock = NSLock()
    private var lines: [String] = []

    init() throws {
        process.executableURL = URL(fileURLWithPath: "/usr/bin/log")
        process.arguments = ["stream", "--level", "debug", "--style", "compact", "--predicate",
                             #"subsystem == "com.apple.BackBoard" AND eventMessage CONTAINS[c] "digitizer""#]
        process.standardOutput = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            for line in String(decoding: handle.availableData, as: UTF8.self).split(separator: "\n") {
                SpikeLog.write("macOS: \(line)")
                self?.lock.withLock { self?.lines.append(String(line)) }
            }
        }
        try process.run()
    }

    func attached(to uuid: String) -> Bool {
        lock.withLock { lines.contains { $0.contains("digitizer attached") && $0.contains(uuid) } }
    }

    func reset() { lock.withLock { lines = [] } }

    func stop() {
        pipe.fileHandleForReading.readabilityHandler = nil
        process.terminate()
    }
}
