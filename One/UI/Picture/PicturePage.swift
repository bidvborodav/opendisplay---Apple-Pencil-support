import SwiftUI

/// Page 2: how all screens behave.
struct PicturePage: View {
    @Binding var mode: CaptureMode
    @Binding var quality: StreamQuality
    /// Live pictures. Each one restarts after a change.
    let live: Int
    let arrange: () -> Void
    /// The number that is lit in the figure and in its row.
    @State var active: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: "2", title: "picture") {}
            ODFigure(mode == .mirror ? .mirroring : .extending, receiver: "a screen", isExample: true,
                     callouts: [.init(number: 1, place: .link, label: "mode"),
                                .init(number: 2, place: .screen, label: "quality")],
                     active: active) { active = $0 }
                .padding(.bottom, ODSpace.s3)
            ODRow(number: 1, label: "mode", note: PictureRules.note(mode, live: live),
                  active: active == 1, onActive: { active = 1 }) {
                ODKeyGroup(label: "mode", options: [(.extend, "extend"), (.mirror, "mirror")], selection: $mode)
            }
            ODRow(number: 2, label: "quality", note: PictureRules.note(quality, live: live),
                  active: active == 2, onActive: { active = 2 }) {
                ODKeyGroup(label: "quality", options: [(.best, "best"), (.balanced, "balanced"), (.fast, "fast")],
                           selection: $quality)
            }
            ODRow(label: "arrangement", note: "put each screen on the side where it stands.", inset: true) {
                ODKey("arrange displays…", action: arrange)
            }
        }
    }
}
