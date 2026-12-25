import SwiftUI

/// Page 0, once: which mac is this? Neither card uses `press`, because both are right.
struct ModePage: View {
    /// The one mode this version of macOS can have. Nil when it can have both.
    var only: AppMode?
    let choose: (AppMode) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: "0", title: "which mac is this?") {}
            Text(only == nil ? "choose one on each mac. you can change it later."
                             : "this macOS can only receive. use this mac as the screen.")
                .od(.body).foregroundStyle(palette.ink)
                .frame(maxWidth: .infinity, minHeight: ODSize.sentence, alignment: .topLeading)
                .padding(.bottom, ODSpace.s3)
            VStack(spacing: ODSpace.s3) {
                card(.transmitter, only == .receiver ? "needs macOS 14 or later." : "you work here. this mac sends its picture.")
                card(.receiver, "this is the spare mac. it becomes a screen.")
            }
        }
    }

    private func card(_ mode: AppMode, _ text: String) -> some View {
        Button { choose(mode) } label: { EmptyView() }
            .buttonStyle(ModeCard(mode: mode, text: text))
            .modifier(ODFocusable())
            .disabled(only != nil && only != mode)
            .accessibilityLabel("\(mode.rawValue), \(text)")
    }
}

private struct ModeCard: ButtonStyle {
    let mode: AppMode
    let text: String

    func makeBody(configuration: Configuration) -> some View {
        Card(mode: mode, text: text, isPressed: configuration.isPressed)
    }

    private struct Card: View {
        let mode: AppMode
        let text: String
        let isPressed: Bool
        @State private var hovers = false
        @Environment(\.odPalette) private var palette
        @Environment(\.isEnabled) private var enabled

        var body: some View {
            HStack(spacing: ODSpace.s3) {
                ODDrawing(180, 104) { pen in
                    pen.mac(CGRect(x: 16, y: 26, width: 56, height: 38), fill: mode == .transmitter ? pen.palette.tx : nil,
                            here: mode == .transmitter)
                    pen.mac(CGRect(x: 108, y: 26, width: 56, height: 38), fill: mode == .receiver ? pen.palette.rx : nil,
                            here: mode == .receiver)
                    pen.line("M78 45h22M94 39l6 6l-6 6")
                }
                .frame(width: Self.art.width, height: Self.art.height)
                .background(palette.panel)
                VStack(alignment: .leading, spacing: 0) {
                    Text(mode.rawValue).od(.lead)
                        .foregroundStyle(enabled ? palette.ink : palette.muted)
                        .frame(height: Self.art.height / 2, alignment: .bottom)
                    Text(text).od(.plain)
                        .foregroundStyle(palette.muted)
                        .frame(height: Self.art.height / 2, alignment: .top)
                }
                .padding(.trailing, ODSpace.s3)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(ODStroke.hair)
            .background(isPressed ? palette.panel : palette.paper)
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(enabled ? palette.ink : palette.edge,
                                   style: StrokeStyle(lineWidth: enabled && hovers ? ODStroke.ring : ODStroke.hair, dash: enabled ? [] : ODStroke.offDash))
            }
            .contentShape(shape)
            .onHover { hovers = $0 }
        }

        private static let art = CGSize(width: 180, height: 104)
        private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: ODRadius.key) }
    }
}
