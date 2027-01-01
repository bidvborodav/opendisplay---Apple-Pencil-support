import SwiftUI

/// The mark and word of a state. Each shape differs, so it reads without
/// colour. Drawn on a 14 × 14 grid. The state's code is for logs only.
struct ODStateMark: View {
    private let mark: StateMarkKind, word: String, receiver: Bool, small: Bool
    @Environment(\.odPalette) private var palette
    private static let gap: CGFloat = 7, smallGap: CGFloat = 5

    /// `small` goes under a device on the map.
    init(_ state: TransmitterState, trouble: TroubleKind? = nil, small: Bool = false) {
        (mark, word, receiver, self.small) = (state.mark, state.word(trouble), false, small)
    }

    init(_ state: ReceiverState, small: Bool = false) {
        (mark, word, receiver, self.small) = (state.mark, state.word, true, small)
    }

    var body: some View {
        let tint = mark == .failed ? palette.fault : palette.ink
        let side = small ? ODSize.smallStateMark : ODSize.stateMark
        HStack(spacing: small ? Self.smallGap : Self.gap) {
            glyph(tint).frame(width: ODSize.stateMark, height: ODSize.stateMark).scaleEffect(side / ODSize.stateMark).frame(width: side, height: side)
            Text(word).od(small ? .plain : .label).foregroundStyle(tint)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word)
        .accessibilityAddTraits(.isStaticText)
    }

    @ViewBuilder private func glyph(_ tint: Color) -> some View {
        let ring = Circle().inset(by: 1.5)
        switch mark {
        case .none:
            ring.stroke(tint, style: StrokeStyle(lineWidth: ODStroke.figure, dash: [2.4, 2.2]))
        case .ready:
            ring.stroke(tint, lineWidth: ODStroke.figure)
        case .busy:
            ring.stroke(tint, lineWidth: ODStroke.figure)
                .background { Circle().inset(by: 1.5).trim(from: 0.25, to: 0.75).rotation(.degrees(180)).fill(tint) }
        case .live:
            ring.fill(receiver ? palette.rx : palette.tx).overlay { ring.stroke(tint, lineWidth: ODStroke.figure) }
        case .asleep:
            path { $0.move(to: CGPoint(x: 1.5, y: 7)); $0.addLine(to: CGPoint(x: 12.5, y: 7)) }
                .stroke(tint, lineWidth: ODStroke.mark)
        case .failed:
            path {
                $0.move(to: CGPoint(x: 2, y: 2)); $0.addLine(to: CGPoint(x: 12, y: 12))
                $0.move(to: CGPoint(x: 12, y: 2)); $0.addLine(to: CGPoint(x: 2, y: 12))
            }
            .stroke(tint, lineWidth: 2.2)
        case .lock:
            ZStack {
                RoundedRectangle(cornerRadius: 1.25, style: .circular)
                    .stroke(tint, lineWidth: ODStroke.figure).frame(width: 9.5, height: 7).position(x: 7, y: 9.5)
                path {
                    $0.move(to: CGPoint(x: 4.5, y: 6)); $0.addLine(to: CGPoint(x: 4.5, y: 4))
                    $0.addArc(center: CGPoint(x: 7, y: 4), radius: 2.5, startAngle: .degrees(180), endAngle: .zero, clockwise: false)
                    $0.addLine(to: CGPoint(x: 9.5, y: 6))
                }
                .stroke(tint, lineWidth: ODStroke.figure)
            }
        case .check:
            ZStack {
                RoundedRectangle(cornerRadius: 1.75, style: .circular)
                    .stroke(tint, lineWidth: ODStroke.figure).frame(width: 8.5, height: 12.5)
                Circle().fill(tint).frame(width: 3.8, height: 3.8)
            }
        }
    }

    private func path(_ draw: (inout Path) -> Void) -> Path { Path(draw) }
}
