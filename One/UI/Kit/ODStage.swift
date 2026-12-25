import SwiftUI

/// The panel over the rows. As tall as the device map, so the controls start on the same line on every page with a drawing.
struct ODStage<Mark: View, Foot: View, Drawing: View>: View {
    /// At the top left.
    @ViewBuilder let mark: Mark
    /// At the bottom, at most two lines.
    @ViewBuilder let foot: Foot
    @ViewBuilder let drawing: Drawing
    @Environment(\.odPalette) private var palette
    private let drawingTop: CGFloat = 56

    var body: some View {
        drawing
            .offset(y: drawingTop)
            .frame(width: ODSize.pageWidth, height: ODSize.map, alignment: .top)
            // VoiceOver reads it before the drawing.
            .overlay(alignment: .topLeading) { mark.padding(ODSpace.s3).accessibilitySortPriority(1) }
            .overlay(alignment: .bottom) {
                foot.multilineTextAlignment(.center).padding(.horizontal, ODSpace.s3).padding(.bottom, ODSpace.s2)
            }
            .background(palette.panel, in: RoundedRectangle(cornerRadius: ODRadius.key))
            .accessibilityElement(children: .contain)
    }
}
