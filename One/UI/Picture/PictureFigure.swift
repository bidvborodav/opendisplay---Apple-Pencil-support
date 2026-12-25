import SwiftUI

/// The drawing of page 2. As tall as the map, so the controls of pages 1 and 2 start on the same line.
/// Its numbers read from top to bottom, like the rows: mode changes what both screens show, quality what the cable carries.
struct PictureFigure: View {
    let mode: CaptureMode
    var caption: String?
    let active: Int?
    let onCallout: (Int) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODFigure(mode == .mirror ? .mirroring : .extending, receiver: "a screen", isExample: true)
            .offset(y: Self.figureTop)
            .frame(width: ODSize.pageWidth, height: ODSize.map, alignment: .top)
            .overlay {
                ODDrawing(ODSize.pageWidth, ODSize.map) { pen in
                    pen.hair("M192 56H88V120M216 56H320V120M204 250V228")
                    for end in [CGPoint(x: 88, y: 120), CGPoint(x: 320, y: 120), CGPoint(x: 204, y: 228)] { pen.dot(end) }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .overlay {
                callout(1, "mode").position(x: 204, y: 56)
                callout(2, "quality").position(x: 204, y: 262)
            }
            .overlay(alignment: .bottom) {
                if let caption { Text(caption).od(.note).foregroundStyle(palette.ink).padding(.bottom, ODSpace.s2) }
            }
            .background(palette.panel, in: RoundedRectangle(cornerRadius: ODRadius.key))
            .accessibilityElement(children: .contain)
    }

    private static let figureTop: CGFloat = 56

    private func callout(_ number: Int, _ label: String) -> some View {
        ODCallout(number: number, active: active == number, label: label) { onCallout(number) }
    }
}
