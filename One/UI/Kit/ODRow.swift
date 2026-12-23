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
                .accessibilityLabel(label ?? "part \(number)")
                .accessibilityAddTraits(active ? .isSelected : [])
        } else {
            Face(number: number, active: active)
        }
    }

    private struct Style: ButtonStyle {
        let number: Int
        let active: Bool
        @Environment(\.isFocused) private var focused
        @Environment(\.odPalette) private var palette

        func makeBody(configuration: Configuration) -> some View {
            Face(number: number, active: active)
                .contentShape(Circle())
                .odFocusRing(focused, color: palette.focus, radius: 10)
                .focusEffectDisabled()
        }
    }

    private struct Face: View {
        let number: Int
        let active: Bool
        @Environment(\.odPalette) private var palette

        var body: some View {
            Text("\(number)").od(.note, medium: true)
                .foregroundStyle(active ? palette.onPress : palette.ink)
                .frame(width: 20, height: 20)
                .background(active ? palette.press : palette.paper, in: Circle())
                .overlay { Circle().strokeBorder(palette.ink, lineWidth: 1) }
        }
    }
}

/// The caption of a callout, with its control. `stacked` puts a wide control
/// under the label.
struct ODRow<Control: View>: View {
    var number: Int?
    let label: String
    var note: String?
    var active = false
    var stacked = false
    /// The pointer or the keyboard came to this row.
    var onActive: () -> Void = {}
    @ViewBuilder let control: Control
    @FocusState private var inside: Bool
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Group { if let number { ODCallout(number: number, active: active) } else { Color.clear } }
                    .frame(width: 20, height: 20)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(label).od(.label).foregroundStyle(palette.ink)
                    if let note { Text(note).od(.note).foregroundStyle(palette.muted) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !stacked { control }
            }
            .fixedSize(horizontal: false, vertical: true)
            if stacked { control }
        }
        .padding(.vertical, 11)
        .frame(minHeight: 61)
        .padding(.top, 1)
        .overlay(alignment: .top) { palette.line.frame(height: 1) }
        .focused($inside)
        .onHover { if $0 { onActive() } }
        .onChange(of: inside) { if inside { onActive() } }
    }
}
