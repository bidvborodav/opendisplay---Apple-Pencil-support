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
            Text(title).od(.lead).padding(.bottom, ODSpace.s1).accessibilityAddTraits(.isHeader)
            Text(text).od(.body).padding(.bottom, ODSpace.s3).accessibilityHidden(onCancel != nil)
            HStack(spacing: ODSpace.s2) { actions }
        }
        .foregroundStyle(palette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(EdgeInsets(top: ODSpace.s3, leading: ODSpace.s4, bottom: ODSpace.s4, trailing: ODSpace.s4)).padding(ODStroke.hair)
        .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.ink, lineWidth: ODStroke.hair) }
        .odFocusRing(focused, color: palette.focus)
        // Behind the content, not around it: keys inside would show the ring too.
        // It stands for the text, so that VoiceOver reads the question when it takes the focus.
        .background {
            if onCancel != nil {
                Color.clear.focusable().focusEffectDisabled().focused($focused)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(title) \(text)")
                    .accessibilityAddTraits(.isStaticText)
            }
        }
        .onExitCommand(perform: onCancel)
        // The exit command alone does not arrive above the page, outside its scroll view.
        .onKeyPress(.escape) {
            guard let onCancel else { return .ignored }
            onCancel()
            return .handled
        }
        // A moment later: a window that opens with the question clears the focus first.
        .onAppear { if onCancel != nil { DispatchQueue.main.async { focused = true } } }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }
}
