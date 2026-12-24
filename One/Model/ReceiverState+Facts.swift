extension ReceiverState {
    /// An old version does not stop the picture, and a failed listener does not end a session.
    init(_ facts: ReceiverFacts) {
        self = if facts.outdated != nil { .update }
        else if facts.streaming { facts.windowHidden ? .hidden : .receiving }
        else if facts.listenerFailed, !facts.connected { .restarting }
        else { .waiting }
    }
}

extension ReceiverFacts {
    /// Such as "3024 × 1900 at 60 fps". Nil without a picture.
    var picture: String? {
        guard streaming else { return nil }
        return "\(pictureWidth) × \(pictureHeight)" + (frameRate.map { " at \($0) fps" } ?? "")
    }
}
