/// What page 2 says under a choice, and in its drawing.
enum PictureRules {
    static func note(_ mode: CaptureMode) -> String {
        switch mode {
        case .extend: "each screen adds space."
        case .mirror: "each screen copies this one."
        }
    }

    static func note(_ quality: StreamQuality) -> String {
        switch quality {
        case .best: "sends the most detail the receiver can show. start here."
        case .balanced: "sends fewer pixels, so motion is smoother."
        case .fast: "sends the fewest pixels. use it when wifi stutters."
        }
    }

    /// `live`: the pictures that run now.
    static func caption(live: Int) -> String? { live > 1 ? "a change here restarts every screen." : nil }
}
