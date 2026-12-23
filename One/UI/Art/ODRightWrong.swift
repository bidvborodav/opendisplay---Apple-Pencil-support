import SwiftUI

/// The right way and the wrong way, side by side. The tick and the cross carry the meaning.
struct ODRightWrong: View {
    let right: (scene: ODStepArt.Scene, text: String)
    let wrong: (scene: ODStepArt.Scene, text: String)
    @Environment(\.odPalette) private var palette

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            side(right, "M4 13l5 6L20 5", palette.ink, "right")
            side(wrong, "M5 5l14 14M19 5L5 19", palette.fault, "wrong")
        }
        .padding(.top, 12)
    }

    private func side(_ way: (scene: ODStepArt.Scene, text: String), _ mark: String, _ tint: Color, _ word: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ODStepArt(scene: way.scene).overlay(alignment: .topLeading) {
                Path(svg: mark).applying(.init(scaleX: 0.75, y: 0.75))
                    .stroke(tint, style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
                    .frame(width: 18, height: 18)
                    .padding(6)
            }
            Text(way.text).od(.note).foregroundStyle(palette.ink)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(word): \(way.text)")
        .accessibilityAddTraits(.isStaticText)
    }
}
