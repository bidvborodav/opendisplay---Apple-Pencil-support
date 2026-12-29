import Foundation

/// The text field on the device corrects itself: dictation, swipe typing and languages that compose
/// their characters replace what they wrote. This finds what to type on the Mac to follow it.
struct TypingBuffer {
    private var sent = ""

    /// `text`: everything in the field now.
    mutating func update(to text: String) -> [Typing] {
        let same = zip(sent, text).prefix { $0 == $1 }.count
        var typed = [Typing](repeating: .key(.delete), count: sent.count - same)
        var plain = ""
        func flush() {
            if !plain.isEmpty { typed.append(.text(plain)) }
            plain = ""
        }
        for character in text.dropFirst(same) {
            switch character {
            case "\n", "\r", "\r\n": flush(); typed.append(.key(.return))
            case "\t": flush(); typed.append(.key(.tab))
            default: plain.append(character)
            }
        }
        flush()
        sent = text
        return typed
    }

    /// The field was emptied, and what the Mac has stays.
    mutating func reset() { sent = "" }
}
