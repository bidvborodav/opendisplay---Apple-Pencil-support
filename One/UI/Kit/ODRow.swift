import SwiftUI

/// A number that ties a part of a figure to its row. A button inside a figure.
struct ODCallout: View {
    let number: Int
    var active = false
    var label: String?
    var action: (() -> Void)?

    var body: some View {
        if let action {
            Button(action: action) { Color.clear }
                .buttonStyle(Style(number: number, active: active))
                .modifier(ODFocusable(radius: ODSize.callout / 2))
                .accessibilityLabel(label ?? "part \(number)")
                .accessibilityAddTraits(active ? .isSelected : [])
        } else {
            Face(number: number, active: active)
        }
    }

    private struct Style: ButtonStyle {
        let number: Int
        let active: Bool

        func makeBody(configuration: Configuration) -> some View {
            Face(number: number, active: active)
                .contentShape(Circle())
        }
    }

    private struct Face: View {
        let number: Int
        let active: Bool
        @Environment(\.odPalette) private var palette

        var body: some View {
            Text("\(number)").od(.note, medium: true)
                .foregroundStyle(active ? palette.onPress : palette.ink)
                .frame(width: ODSize.callout, height: ODSize.callout)
                .background(active ? palette.press : palette.paper, in: Circle())
                .overlay { Circle().strokeBorder(palette.ink, lineWidth: ODStroke.hair) }
        }
    }
}

/// The caption of a callout, with its control. `stacked` puts a wide control
/// under the label.
struct ODRow<Control: View>: View {
    /// What is above it: another row or a panel, or the top of the page.
    enum Start { case line, page }

    var start = Start.line
    var number: Int?
    /// Nil when the key says it.
    var label: String?
    var note: String?
    var active = false
    var stacked = false
    /// Another row on the page has a number: keep its column.
    var inset = false
    /// At least.
    var height = ODSize.row
    /// The pointer or the keyboard came to this row.
    var onActive: () -> Void = {}
    @ViewBuilder let control: Control
    @FocusState private var inside: Bool
    @Environment(\.odPalette) private var palette
    private static var inset: CGFloat { ODSpace.s3 - ODStroke.hair }

    var body: some View {
        VStack(alignment: .leading, spacing: ODSpace.s3) {
            HStack(spacing: ODSpace.s3) {
                if number != nil || inset {
                    Group { if let number { ODCallout(number: number, active: active) } else { Color.clear } }
                        .frame(width: ODSize.callout, height: ODSize.callout)
                        .frame(maxHeight: .infinity, alignment: note == nil ? .center : .top)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 0) {
                    if let label { Text(label).od(.label).foregroundStyle(palette.ink) }
                    if let note { Text(note).od(.note).foregroundStyle(palette.muted) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !stacked { control }
            }
            .fixedSize(horizontal: false, vertical: true)
            if stacked { control }
        }
        .padding(.top, start == .page ? 0 : Self.inset)
        .padding(.bottom, Self.inset)
        .frame(minHeight: start == .page ? height - Self.inset : height)
        // A tall page offers less height than its rows need, and a minimum alone would accept that.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, ODStroke.hair)
        .overlay(alignment: .top) { if start == .line { palette.line.frame(height: ODStroke.hair) } }
        .focused($inside)
        .onHover { if $0 { onActive() } }
        .onChange(of: inside) { if inside { onActive() } }
    }
}
