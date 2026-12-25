import SwiftUI

/// One line of text to edit, on a line.
struct ODField: View {
    private static let width: CGFloat = 170
    let label: String
    let prompt: String
    @Binding var text: String
    @FocusState private var focused: Bool
    @Environment(\.odPalette) private var palette
    @Environment(\.odWholeSheet) private var isPicture

    var body: some View {
        Group {
            // A picture cannot hold a system field.
            if isPicture {
                Text(text.isEmpty ? prompt : text).od(.plain)
            } else {
                TextField(label, text: $text, prompt: Text(prompt).foregroundColor(palette.muted))
                    .textFieldStyle(.plain)
                    .font(.custom("Geist-Regular", fixedSize: 14))
                    .focusEffectDisabled()
                    .focused($focused)
                    .accessibilityLabel(label)
            }
        }
        .foregroundStyle(palette.ink)
        .padding(.horizontal, ODStroke.ring)
        .frame(width: Self.width, height: ODSize.key, alignment: .leading)
        .overlay(alignment: .bottom) { palette.ink.frame(height: ODStroke.hair) }
        .odFocusRing(focused, color: palette.focus)
    }
}
