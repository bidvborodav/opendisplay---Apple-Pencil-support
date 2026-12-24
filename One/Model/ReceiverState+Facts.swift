extension ReceiverState {
    /// Borrowed input comes first: turning it off must ask, whatever else is going on.
    /// An old version does not stop the picture, and a failed listener does not end a session.
    init(_ facts: ReceiverFacts) {
        self = if facts.inputHere { .shared }
        else if facts.outdated != nil { .update }
        else if facts.streaming { facts.windowHidden ? .hidden : .receiving }
        else if facts.listenerFailed, !facts.connected { .restarting }
        else { .waiting }
    }
}

extension ReceiverFacts {
    /// Without a session it is the cable, so that input sharing can be set up before.
    var link: DeviceLink { connected && !onCable ? .wifi : .cable }

    /// Such as "3024 × 1900 at 60 fps". Nil without a picture.
    var picture: String? {
        guard streaming else { return nil }
        return "\(pictureWidth) × \(pictureHeight)" + (frameRate.map { " at \($0) fps" } ?? "")
    }
}
