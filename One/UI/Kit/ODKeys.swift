import SwiftUI

extension View {
    /// The focus ring: 2 pt. A negative offset draws it inside.
    func odFocusRing(_ on: Bool, color: Color, radius: CGFloat = ODRadius.key, offset: CGFloat = ODStroke.ring) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: max(0, radius + offset))
                .strokeBorder(color, lineWidth: ODStroke.ring)
                .padding(offset < 0 ? -offset : -offset - ODStroke.ring)
                .opacity(on ? 1 : 0)
        }
        .background { if on { ODReveal() } }
    }
}

/// Scrolls the page to the control that has the focus. SwiftUI leaves it hidden.
private struct ODReveal: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { Reveal() }
    func updateNSView(_ view: NSView, context: Context) {}

    private final class Reveal: NSView {
        override func viewDidMoveToWindow() {
            // After the layout: before it, the view has no size.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.window != nil else { return }
                self.scrollToVisible(self.bounds.insetBy(dx: 0, dy: -16))
            }
        }
    }
}

/// The manual's ring in place of the system's. Goes on the button itself:
/// a button style is not told about the focus.
struct ODFocusable: ViewModifier {
    var radius: CGFloat = ODRadius.key
    var offset: CGFloat = ODStroke.ring
    @FocusState private var focused: Bool
    @Environment(\.odPalette) private var palette

    func body(content: Content) -> some View {
        content
            .focusEffectDisabled()
            .focused($focused)
            .odFocusRing(focused, color: palette.focus, radius: radius, offset: offset)
    }
}

/// A key. One `press` key on a page at most; `fault` only inside a confirmation.
struct ODKeyStyle: ButtonStyle {
    enum Kind { case plain, press, fault }
    var kind = Kind.plain

    func makeBody(configuration: Configuration) -> some View {
        Key(kind: kind, configuration: configuration)
    }

    private struct Key: View {
        let kind: Kind
        let configuration: Configuration
        @State private var hovers = false
        @Environment(\.odPalette) private var palette
        @Environment(\.isEnabled) private var enabled

        var body: some View {
            configuration.label
                .lineLimit(1)
                .foregroundStyle(text)
                .padding(.horizontal, ODSpace.s3 + ODStroke.hair)
                .frame(height: ODSize.key)
                .background(fill, in: shape)
                .overlay {
                    shape.strokeBorder(border, style: StrokeStyle(lineWidth: ODStroke.hair, dash: enabled ? [] : ODStroke.offDash))
                }
                .brightness(kind == .press && configuration.isPressed ? -0.08 : 0)
                .contentShape(shape)
                .onHover { hovers = $0 }
        }

        private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: ODRadius.key) }

        private var text: Color {
            guard enabled else { return palette.muted }
            switch kind {
            case .plain: return palette.ink
            case .press: return palette.onPress
            case .fault: return palette.fault
            }
        }

        private var fill: Color {
            guard enabled, kind != .press else { return enabled ? palette.press : palette.paper }
            return configuration.isPressed ? palette.panel : palette.paper
        }

        private var border: Color {
            guard enabled else { return palette.edge }
            switch kind {
            case .press: return palette.onPress
            case _ where hovers: return palette.ink
            case .plain: return palette.edge
            case .fault: return palette.fault
            }
        }
    }
}

struct ODKey: View {
    let title: String
    var kind = ODKeyStyle.Kind.plain
    let action: () -> Void

    init(_ title: String, kind: ODKeyStyle.Kind = .plain, action: @escaping () -> Void) {
        self.title = title
        self.kind = kind
        self.action = action
    }

    var body: some View {
        Button(action: action) { Text(title).od(.label) }.buttonStyle(ODKeyStyle(kind: kind)).modifier(ODFocusable())
    }
}

/// Two to four choices that exclude each other. Arrows move the focus and
/// Space chooses, because some choices restart a picture.
struct ODKeyGroup<Value: Hashable>: View {
    let label: String
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    /// Fills this width. What the titles leave is shared equally.
    var width: CGFloat?
    /// Every key has the same width, whatever its title.
    var equal = false
    @FocusState private var focus: Value?
    @Environment(\.odPalette) private var palette
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let on = option.value == selection
                if option.value != options.first?.value { palette.edge.frame(width: ODStroke.hair, height: ODSize.keyFace) }
                Button { if !on { selection = option.value } } label: {
                    Text(option.title).od(.plain, medium: on)
                        .lineLimit(1)
                        .foregroundStyle(on ? palette.paper : palette.ink)
                        .padding(.horizontal, equal ? 0 : padding)
                        .frame(width: equal ? width.map { ($0 - CGFloat(options.count + 1) * ODStroke.hair) / CGFloat(options.count) } : nil, height: ODSize.keyFace)
                        .background(on ? palette.ink : palette.paper)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .focused($focus, equals: option.value)
                .odFocusRing(focus == option.value, color: on ? palette.focusOnInk : palette.focus, offset: -ODStroke.hair)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(ODStroke.hair)
        .background(palette.paper)
        .clipShape(RoundedRectangle(cornerRadius: ODRadius.key))
        .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.edge, lineWidth: ODStroke.hair) }
        .fixedSize()
        .onMoveCommand(perform: move)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }

    private static var ownPadding: CGFloat { 10 }

    private var padding: CGFloat {
        guard let width else { return Self.ownPadding }
        let titles = options.reduce(0) { $0 + odTextWidth($1.title, .plain, medium: $1.value == selection) }
        // The border on both sides, and a line between two keys.
        return (width - CGFloat(options.count + 1) * ODStroke.hair - titles) / CGFloat(options.count) / 2
    }

    private func move(_ way: MoveCommandDirection) {
        guard way == .left || way == .right,
              let at = options.firstIndex(where: { $0.value == focus }) else { return }
        let next = at + ((way == .right) == (direction == .leftToRight) ? 1 : -1)
        if options.indices.contains(next) { focus = options[next].value }
    }
}

/// A switch that also says "on" or "off". Use as `.toggleStyle(ODSwitchStyle())`.
struct ODSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { Switch(configuration: configuration) }

    private struct Switch: View {
        private static let track = CGSize(width: 40, height: 22), knob: CGFloat = 16
        private static let gap = (track.height - knob) / 2
        /// As wide as "off", so that the switch does not move.
        private static let word: CGFloat = 20
        let configuration: Configuration
        @FocusState private var focused: Bool
        @Environment(\.odPalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var still

        var body: some View {
            let on = configuration.isOn
            Button { configuration.isOn.toggle() } label: {
                HStack(spacing: ODSpace.s2) {
                    RoundedRectangle(cornerRadius: ODRadius.key)
                        .fill(on ? palette.tx : palette.paper)
                        .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.ink, lineWidth: ODStroke.hair) }
                        .overlay(alignment: .leading) {
                            RoundedRectangle(cornerRadius: ODRadius.key / 2)
                                .fill(on ? palette.onRole : palette.ink)
                                .frame(width: Self.knob, height: Self.knob)
                                .offset(x: on ? Self.track.width - Self.knob - Self.gap : Self.gap)
                                .animation(still ? nil : .easeInOut(duration: 0.12), value: on)
                        }
                        .frame(width: Self.track.width, height: Self.track.height)
                    Text(on ? "on" : "off").od(.plain)
                        .foregroundStyle(palette.ink)
                        .frame(width: Self.word, alignment: .leading)
                }
                .frame(height: ODSize.key)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .focused($focused)
            .odFocusRing(focused, color: palette.focus, radius: ODRadius.none)
            .accessibilityRepresentation {
                Toggle(isOn: configuration.$isOn) { configuration.label }
            }
        }
    }
}
