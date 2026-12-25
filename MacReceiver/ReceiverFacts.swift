/// What the receiver knows about itself, for a screen to show. The status texts say the same in words.
struct ReceiverFacts: Equatable {
    /// The two ends run versions that do not match: which one is too old.
    enum Outdated { case thisMac, otherMac }

    var connected = false
    /// The session runs over a direct cable, not over a network.
    var onCable = false
    /// Connected, and the shape of the picture is known.
    var streaming = false
    /// The first picture of this session has arrived. `streaming` can be earlier.
    var hasPicture = false
    /// The user closed or minimized the video window.
    var windowHidden = false
    /// The other Mac's mouse and keyboard are working on this desktop.
    var inputHere = false
    /// The listener failed and is started again. A live session is not affected.
    var listenerFailed = false
    /// Lasts until the next session, so the reason stays readable after a drop.
    var outdated: Outdated?
    /// Why the sender closed the session. Nil when it did not say, and from the next session on.
    var ending: SessionEnding?
    /// Encoded pixels.
    var pictureWidth = 0
    var pictureHeight = 0
    /// The sender's limit, not a measurement. Nil when it did not say (old senders).
    var frameRate: Int?
}
