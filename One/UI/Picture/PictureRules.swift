/// What page 2 says under a choice. With two or more live pictures it warns instead.
enum PictureRules {
    static func note(_ mode: CaptureMode, live: Int) -> String {
        if live > 1 { return warning }
        return switch mode {
        case .extend: "each screen adds space."
        case .mirror: "each screen copies this one."
        }
    }

    static func note(_ quality: StreamQuality, live: Int) -> String {
        if live > 1 { return warning }
        return switch quality {
        case .best: "sends the most detail the receiver can show. start here."
        case .balanced: "sends fewer pixels, so motion is smoother."
        case .fast: "sends the fewest pixels. use it when wifi stutters."
        }
    }

    private static let warning = "changes every screen. each one restarts."
}
