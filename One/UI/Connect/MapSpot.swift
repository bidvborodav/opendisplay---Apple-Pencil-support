import SwiftUI

/// The frame of a part of the drawing: of the one whose options are open, and of the one under the pointer. It is a layer of
/// its own, below the cables, so that a cable always reaches its device.
struct MapFrame: View {
    enum Look { case off, over, on }
    let frame: CGRect, look: Look
    @Environment(\.odPalette) private var palette

    var body: some View {
        RoundedRectangle(cornerRadius: ODRadius.key)
            .fill(look == .on ? palette.paper : .clear)
            .overlay {
                RoundedRectangle(cornerRadius: ODRadius.key)
                    .strokeBorder(look == .on ? palette.ink : look == .over ? palette.edge : .clear, lineWidth: ODStroke.hair)
            }
            .frame(width: frame.width, height: frame.height)
            .position(x: frame.midX, y: frame.midY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A part of the drawing that can be pressed, on the whole of its frame: its picture, its name and its state.
struct MapSpot<Art: View, Words: View>: View {
    let frame: CGRect
    /// Where the picture starts, from the top of the frame.
    let top: CGFloat
    let look: MapFrame.Look
    let onHover: (Bool) -> Void
    let action: () -> Void
    @ViewBuilder let art: Art
    @ViewBuilder let words: Words

    var body: some View {
        Button(action: action) { words }
            .buttonStyle(Style(art: art, top: top))
            .frame(width: frame.width, height: frame.height)
            .modifier(ODFocusable())
            .onHover(perform: onHover)
            .accessibilityAddTraits(look == .on ? .isSelected : [])
    }

    private struct Style: ButtonStyle {
        let art: Art, top: CGFloat

        func makeBody(configuration: Configuration) -> some View {
            VStack(spacing: 0) { art.scaleEffect(configuration.isPressed ? 0.96 : 1); configuration.label }
                .padding(.top, top)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(Rectangle())
        }
    }
}

/// A name on the drawing. What has options shows a chevron beside it, under the pointer and while they are open. It hangs
/// there, so the name never moves.
struct MapName: View {
    private static let arrow: CGFloat = 10, gap: CGFloat = 6
    let name: String
    var medium = false
    let opens: Bool
    let look: MapFrame.Look
    @Environment(\.odPalette) private var palette
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(name).od(.note, medium: medium).lineLimit(1).foregroundStyle(palette.ink).fixedSize()
            .overlay(alignment: .trailing) {
                if opens {
                    ODDrawing(10, 10) { $0.line("M.75 3l4.25 4.25l4.25 -4.25") }
                        .frame(width: Self.arrow)
                        .rotationEffect(.degrees(look == .on ? 180 : 0))
                        .opacity(look != .off || isFocused ? 1 : 0)
                        .offset(x: Self.arrow + Self.gap)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: look)
                }
            }
    }
}

/// Circles around this mac. They say that more can join, and fade when others are there.
struct MapRings: View {
    let centre: CGPoint, isFaint: Bool
    @Environment(\.odPalette) private var palette

    var body: some View {
        ZStack {
            ForEach(Array(stride(from: 100, through: 400, by: 50)), id: \.self) {
                Circle().stroke(palette.edge, style: StrokeStyle(lineWidth: ODStroke.hair, dash: [2, 7])).frame(width: CGFloat($0) * 2, height: CGFloat($0) * 2)
            }
        }
        .position(centre)
        .opacity(isFaint ? 0.45 : 1)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
