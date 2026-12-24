import SwiftUI

/// Read before a risky action. With `onCancel` it asks a question: it takes
/// the focus, and Escape cancels.
struct ODNotice<Actions: View>: View {
    var title = "read this first"
    let text: String
    var onCancel: (() -> Void)?
    @ViewBuilder let actions: Actions
    @FocusState private var focused: Bool
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).od(.lead).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
            Text(text).od(.body).padding(.bottom, 12)
            HStack(spacing: 8) { actions }
        }
        .foregroundStyle(palette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(EdgeInsets(top: 13, leading: 17, bottom: 17, trailing: 17))
        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(palette.ink, lineWidth: 1) }
        .odFocusRing(focused, color: palette.focus)
        // Behind the content, not around it: keys inside would show the ring too.
        .background { Color.clear.focusable(onCancel != nil).focusEffectDisabled().focused($focused) }
        .onExitCommand(perform: onCancel)
        // The exit command alone does not arrive above the page, outside its scroll view.
        .onKeyPress(.escape) {
            guard let onCancel else { return .ignored }
            onCancel()
            return .handled
        }
        .onAppear {
            guard onCancel != nil else { return }
            focused = true
            AccessibilityNotification.Announcement(text).post()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}
