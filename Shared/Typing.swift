import Foundation

/// What a person typed on the receiver's keyboard (PROTOCOL.md 6.10).
enum Typing: Equatable {
    enum Key: String, CaseIterable { case `return`, delete, tab, escape, left, right, up, down }

    case text(String)
    case key(Key)

    /// Nil if the message is malformed.
    init?(message: [String: Any]) {
        if let text = message["text"] as? String, !text.isEmpty {
            self = .text(text)
        } else if let key = (message["key"] as? String).flatMap(Key.init) {
            self = .key(key)
        } else {
            return nil
        }
    }

    var message: [String: Any] {
        switch self {
        case .text(let text): return ["type": WireMessage.typing, "text": text]
        case .key(let key): return ["type": WireMessage.typing, "key": key.rawValue]
        }
    }
}
