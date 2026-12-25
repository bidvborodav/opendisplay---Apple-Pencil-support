import SwiftUI

/// The right way and the wrong way, side by side. The tick and the cross carry the meaning.
struct ODRightWrong: View {
    let right: (scene: ODStepArt.Scene, text: String)
    let wrong: (scene: ODStepArt.Scene, text: String)
    @Environment(\.odPalette) private var palette
    /// The marks are drawn on a grid of 24.
    private static let markScale = ODSize.tick / 24

    var body: some View {
        HStack(alignment: .top, spacing: ODSpace.s3) {
            side(right, "M4 13l5 6L20 5", palette.ink, "right")
            side(wrong, "M5 5l14 14M19 5L5 19", palette.fault, "wrong")
        }
        .padding(.top, ODSpace.s3)
    }

    private func side(_ way: (scene: ODStepArt.Scene, text: String), _ mark: String, _ tint: Color, _ word: String) -> some View {
        VStack(alignment: .leading, spacing: ODSpace.label) {
            ODStepArt(scene: way.scene).overlay(alignment: .topLeading) {
                Path(svg: mark).applying(.init(scaleX: Self.markScale, y: Self.markScale))
                    .stroke(tint, style: StrokeStyle(lineWidth: ODStroke.mark * Self.markScale, lineCap: .round, lineJoin: .round))
                    .frame(width: ODSize.tick, height: ODSize.tick)
                    .padding(ODSpace.label)
            }
            Text(way.text).od(.note).foregroundStyle(palette.ink)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(word): \(way.text)")
        .accessibilityAddTraits(.isStaticText)
    }
}
