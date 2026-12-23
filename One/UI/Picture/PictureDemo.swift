#if DEBUG
import SwiftUI

/// Page 2 with sample settings, to compare and to test.
struct PictureDemo: View {
    @State var mode = CaptureMode.extend
    @State var quality = StreamQuality.best
    var live = 1
    var active: Int?
    @State private var page = 2
    @State private var pressed = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: ["connect", "picture", "permissions", "app"]) {
            Text(pressed).od(.note).foregroundStyle(palette.muted)
        } notice: {} content: {
            PicturePage(mode: $mode, quality: $quality, live: live, arrange: { pressed = "opened displays" }, active: active)
        }
    }

    @MainActor static var views: [String: () -> AnyView] {
        ["picture": PictureDemo(),
         "picture-mirror": PictureDemo(mode: .mirror),
         "picture-balanced": PictureDemo(quality: .balanced),
         "picture-fast": PictureDemo(quality: .fast),
         "picture-mode": PictureDemo(active: 1),
         "picture-quality": PictureDemo(active: 2),
         "picture-two": PictureDemo(live: 2),
         "picture-two-mirror": PictureDemo(mode: .mirror, live: 2)]
            .mapValues { demo in { AnyView(demo) } }
    }
}
#endif
