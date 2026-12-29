import SwiftUI

/// Opens the keyboard. It floats over the picture: drag it along either side, where it stays.
/// While nobody uses it, it is a slim tab at the edge, since it covers a part of the Mac's desktop.
struct KeyboardButton: View {
    /// The camera cutout is at the left or right side, halfway down.
    let cutoutAtSide: Bool
    let action: () -> Void

    @AppStorage("keyboardButtonOnRight") private var onRight = false
    /// 0 at the top, 1 at the bottom.
    @AppStorage("keyboardButtonHeight") private var height = 0.5
    @State private var dragged: CGPoint?
    @State private var tucked = false

    private let size: CGFloat = 44
    private let margin: CGFloat = 8
    /// What shows of the tab. The rest of it is past the edge, so that only its inner corners are round.
    private let tabWidth: CGFloat = 10
    /// How far beside the tab a finger still hits it.
    private let reach: CGFloat = 20

    var body: some View {
        GeometryReader { area in
            let isTab = tucked && dragged == nil
            ZStack {
                Image(systemName: "keyboard")
                    .font(.title3)
                    .opacity(isTab ? 0 : 1)
                Capsule()
                    .frame(width: 3, height: 24)
                    .opacity(isTab ? 0.5 : 0)
            }
                .foregroundColor(.primary)
                .frame(width: isTab ? tabWidth : size, height: isTab ? 64 : size)
                .padding(onRight ? .trailing : .leading, isTab ? size - tabWidth : 0)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: isTab ? 6 : size / 2))
                .shadow(radius: dragged == nil ? 2 : 8)
                // Wider than it looks: a finger is.
                .padding(onRight ? .leading : .trailing, isTab ? reach : 0)
                .contentShape(Rectangle())
                .position(dragged ?? rest(in: area.size, isTab: isTab))
                .gesture(
                    DragGesture(minimumDistance: 8, coordinateSpace: .named("picture"))
                        .onChanged { dragged = $0.location }
                        .onEnded { drag in
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                onRight = drag.location.x > area.size.width / 2
                                let inset = size / 2 + margin
                                height = min(max(0, (drag.location.y - inset) / max(1, area.size.height - 2 * inset)), 1)
                                dragged = nil
                            }
                        }
                )
                .simultaneousGesture(TapGesture().onEnded(action))
                .accessibilityElement()
                .accessibilityLabel("Keyboard")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(.default, action)
                .accessibilityAction(named: "Move to Other Side") { onRight.toggle() }
        }
        .coordinateSpace(name: "picture")
        .task(id: dragged == nil) {
            tucked = false
            guard dragged == nil, (try? await Task.sleep(nanoseconds: 3_000_000_000)) != nil else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { tucked = true }
        }
    }

    private func rest(in area: CGSize, isTab: Bool) -> CGPoint {
        let inset = size / 2 + margin
        var y = inset + max(1, area.height - 2 * inset) * height
        let middle = area.height / 2
        if cutoutAtSide, abs(y - middle) < 105 { y = y < middle ? middle - 105 : middle + 105 }
        // The tab with its hidden part and the room for the finger is `size + reach` wide.
        let x = isTab ? tabWidth - size + (size + reach) / 2 : inset
        return CGPoint(x: onRight ? area.width - x : x, y: y)
    }
}
