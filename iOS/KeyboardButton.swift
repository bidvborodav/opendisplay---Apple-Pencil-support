import SwiftUI

/// Opens the keyboard. It floats over the picture: drag it along either side, where it stays.
/// It fades while nobody uses it, since it covers a part of the Mac's desktop.
struct KeyboardButton: View {
    let action: () -> Void

    @AppStorage("keyboardButtonOnRight") private var onRight = false
    /// 0 at the top, 1 at the bottom.
    @AppStorage("keyboardButtonHeight") private var height = 0.5
    @State private var dragged: CGPoint?
    @State private var faded = false

    private let size: CGFloat = 44
    private let margin: CGFloat = 8

    var body: some View {
        GeometryReader { area in
            let inset = size / 2 + margin
            let room = max(1, area.size.height - 2 * inset)
            let rest = CGPoint(x: onRight ? area.size.width - inset : inset, y: inset + room * height)
            Image(systemName: "keyboard")
                .font(.title3)
                .foregroundColor(.primary)
                .frame(width: size, height: size)
                .background(.regularMaterial, in: Circle())
                .shadow(radius: dragged == nil ? 2 : 8)
                .opacity(faded && dragged == nil ? 0.4 : 1)
                .contentShape(Circle())
                .position(dragged ?? rest)
                .gesture(
                    DragGesture(minimumDistance: 8, coordinateSpace: .named("picture"))
                        .onChanged { dragged = $0.location }
                        .onEnded { drag in
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                onRight = drag.location.x > area.size.width / 2
                                height = min(max(0, (drag.location.y - inset) / room), 1)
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
            faded = false
            guard dragged == nil, (try? await Task.sleep(nanoseconds: 3_000_000_000)) != nil else { return }
            withAnimation(.easeOut(duration: 0.4)) { faded = true }
        }
    }
}
