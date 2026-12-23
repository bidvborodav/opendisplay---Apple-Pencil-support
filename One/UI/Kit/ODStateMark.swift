import SwiftUI

/// The mark, word and code of a state. Each shape differs, so it reads
/// without colour. Drawn on a 14 × 14 grid.
struct ODStateMark: View {
    private let mark: StateMarkKind, word: String, code: String, receiver: Bool
    @Environment(\.odPalette) private var palette

    init(_ state: TransmitterState) { (mark, word, code, receiver) = (state.mark, state.word, state.code, false) }
    init(_ state: ReceiverState) { (mark, word, code, receiver) = (state.mark, state.word, state.code, true) }

    var body: some View {
        let tint = mark == .failed ? palette.fault : palette.ink
        HStack(spacing: 7) {
            glyph(tint).frame(width: 14, height: 14)
            Text(word).od(.label).foregroundStyle(tint)
            Text(code).od(.note).foregroundStyle(palette.muted)
        }
        .fixedSize()
        // The code is for reading and quoting, not for hearing.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word)
        .accessibilityAddTraits(.isStaticText)
    }

    @ViewBuilder private func glyph(_ tint: Color) -> some View {
        let ring = Circle().inset(by: 1.5)
        switch mark {
        case .none:
            ring.stroke(tint, style: StrokeStyle(lineWidth: 1.5, dash: [2.4, 2.2]))
        case .ready:
            ring.stroke(tint, lineWidth: 1.5)
        case .busy:
            ring.stroke(tint, lineWidth: 1.5)
                .background { Circle().inset(by: 1.5).trim(from: 0.25, to: 0.75).rotation(.degrees(180)).fill(tint) }
        case .live:
            ring.fill(receiver ? palette.rx : palette.tx).overlay { ring.stroke(tint, lineWidth: 1.5) }
        case .asleep:
            path { $0.move(to: CGPoint(x: 1.5, y: 7)); $0.addLine(to: CGPoint(x: 12.5, y: 7)) }
                .stroke(tint, lineWidth: 3)
        case .failed:
            path {
                $0.move(to: CGPoint(x: 2, y: 2)); $0.addLine(to: CGPoint(x: 12, y: 12))
                $0.move(to: CGPoint(x: 12, y: 2)); $0.addLine(to: CGPoint(x: 2, y: 12))
            }
            .stroke(tint, lineWidth: 2.2)
        case .check:
            ZStack {
                RoundedRectangle(cornerRadius: 1.75, style: .circular)
                    .stroke(tint, lineWidth: 1.5).frame(width: 8.5, height: 12.5)
                Circle().fill(tint).frame(width: 3.8, height: 3.8)
            }
        }
    }

    private func path(_ draw: (inout Path) -> Void) -> Path { Path(draw) }
}
