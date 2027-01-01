import SwiftUI

/// A page that is one drawing. The words and the options stand on the tabs, over it, and while the options are open the drawing
/// makes room. One value moves both, so they move as one.
struct ODDeck<Keys: View, Strip: View, Options: View, Drawing: View>: View {
    /// How far the drawing stands under the top of the page.
    let top: CGFloat
    let hasStrip: Bool
    let isOpen: Bool
    /// The second half of a double click can land here too: the drawing has moved by then.
    let pressBeside: () -> Void
    @ViewBuilder let keys: Keys
    @ViewBuilder let strip: Strip
    @ViewBuilder let options: Options
    @ViewBuilder let drawing: Drawing
    @Environment(\.odPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            palette.panel.contentShape(Rectangle()).onTapGesture { if isOpen { pressBeside() } }.accessibilityHidden(true)
            // As one picture: without the group each part of it moves at its own time.
            drawing.geometryGroup().offset(y: top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        // What the options cover cannot be reached.
        .overlay(alignment: .bottom) {
            if !isOpen {
                HStack { keys }
                    .padding(.horizontal, ODSpace.s4)
                    .padding(.bottom, ODSpace.s4 + (hasStrip ? ODSize.readout : 0))
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .bottom) {
            if hasStrip { strip.disabled(isOpen).allowsHitTesting(!isOpen).accessibilityHidden(isOpen).transition(.move(edge: .bottom)) }
        }
        .overlay(alignment: .bottom) { if isOpen { options.transition(.move(edge: .bottom)) } }
        .clipped()
        .animation(reduceMotion ? nil : .od, value: isOpen)
        .animation(reduceMotion ? nil : .od, value: top)
        .animation(reduceMotion ? nil : .od, value: hasStrip)
    }
}

/// The one sentence of page 1, for what the person has to do now.
struct ODStrip<Key: View>: View {
    let line: StripLine
    /// Opens the options it speaks about. Nil when a press leads nowhere, or a key does it.
    var onPress: (() -> Void)?
    @ViewBuilder let key: Key
    @Environment(\.odPalette) private var palette

    var body: some View {
        HStack(spacing: ODSpace.s3) {
            if let onPress {
                Button(action: onPress) { words(opens: true) }
                    .buttonStyle(Plain())
                    .modifier(ODFocusable(radius: ODRadius.none, offset: -ODStroke.mark))
                    .accessibilityLabel(line.text.odSpoken)
                    .accessibilityHint("shows the options")
            } else {
                words(opens: false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(line.text.odSpoken)
                    .accessibilityAddTraits(.isStaticText)
            }
            key
        }
        .padding(.trailing, ODSpace.s4)
        .padding(.top, ODStroke.hair)
        .frame(height: ODSize.readout)
        .background(palette.paper)
        .overlay(alignment: .top) { palette.ink.frame(height: ODStroke.hair) }
    }

    private func words(opens: Bool) -> some View {
        HStack(spacing: ODSpace.s4) {
            ODPictogram(picture: line.picture)
            Text(line.text).od(.body).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
            if opens { ODChevron(way: .up) }
        }
        .foregroundStyle(palette.ink)
        .padding(.leading, ODSpace.s4)
        .frame(maxHeight: .infinity)
        .contentShape(Rectangle())
    }

    /// The plain style would dim it while the options cover it.
    private struct Plain: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View { configuration.label }
    }
}

/// Up or down: what opens, and what folds away.
struct ODChevron: View {
    enum Way { case up, down }
    let way: Way

    var body: some View {
        ODDrawing(12, 12) { $0.line(way == .up ? "M2 8l4 -4l4 4" : "M2 4l4 4l4 -4") }
            .frame(width: ODSize.chevron).accessibilityHidden(true)
    }
}

/// What the sentence is about.
private struct ODPictogram: View {
    let picture: StripLine.Picture

    var body: some View {
        ODDrawing(ODSize.pictogram.width, ODSize.pictogram.height, draw: draw)
            .frame(width: ODSize.pictogram.width, height: ODSize.pictogram.height).accessibilityHidden(true)
    }

    private func draw(_ pen: ODPen) {
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) { pen.line(Path(x: x, y: y, w: w, h: h, r: r)) }
        func arc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ from: Double, _ to: Double) -> Path {
            Path { $0.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false) }
        }
        switch picture {
        case .mac: box(10, 5, 32, 23, 2.5); pen.line("M5 32h42"); box(21.5, 12, 9, 9, 2)
        case .pad: box(8, 5, 36, 28, 4); box(20.5, 13.5, 11, 11, 2.5); pen.line(arc(26, 19, 10.5, 0, 360), dash: [3, 3.6])
        case .lock:
            box(15, 17, 22, 17, 2.5)
            pen.line(arc(26, 12.5, 6, 180, 360)); pen.line("M20 17v-4.5M32 17v-4.5")
            pen.dot(CGPoint(x: 26, y: 25.5))
        case .bad: box(6, 9, 40, 23, 3); pen.line(Path(svg: "M21 15.5l10 10M31 15.5l-10 10"), stroke: pen.palette.fault, width: 2.5)
        case .keys: box(4, 11, 44, 20, 3); pen.line("M10 17h.1M16 17h.1M22 17h.1M28 17h.1M34 17h.1M42 17h.1M10 25h.1M42 25h.1M17 25h18")
        case .again: pen.line(arc(26, 20, 11, 0, 313)); pen.line("M34 5v7.5h-7.5")
        }
    }
}

/// The options of one part of the drawing. Built like the tabs: solid paper, square, a line on top. As high as what is in it,
/// and it scrolls when that is more than the page.
struct ODOptions<End: View, Content: View>: View {
    let title: String
    /// A question wants Escape for itself.
    var hasEscape = true
    let onHide: () -> Void
    /// The main action, beside *hide*.
    @ViewBuilder let end: End
    @ViewBuilder let content: Content
    @Environment(\.odPalette) private var palette
    @Environment(\.odWholeSheet) private var whole

    var body: some View {
        Group {
            if whole { page } else {
                FitHeight { ScrollView { page.background { ODThinScroller() } }.scrollBounceBehavior(.basedOnSize) }
            }
        }
        .padding(.top, ODStroke.hair)
        .background(palette.paper)
        .overlay(alignment: .top) { palette.ink.frame(height: ODStroke.hair) }
        .contentShape(Rectangle())
        .focusSection()
        // Escape folds it wherever the focus is.
        .background {
            Button("", action: onHide).keyboardShortcut(hasEscape ? .cancelAction : nil).focusable(false).opacity(0).accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("options of \(title)")
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: ODSpace.s3) {
                Text(title).od(.lead).lineLimit(1).truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .help(title)
                    .accessibilityAddTraits(.isHeader)
                end
                Button(action: onHide) {
                    HStack(spacing: ODSpace.label) { Text("hide").od(.label); ODChevron(way: .down) }
                        .frame(height: ODSize.key)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .modifier(ODFocusable())
                .accessibilityLabel("hide the options")
            }
            .foregroundStyle(palette.ink)
            .frame(minHeight: ODSize.optionsHead)
            content
        }
        .padding(.horizontal, ODSpace.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A scroll view that is as high as its content while there is room.
private struct FitHeight: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideal = subviews[0].sizeThatFits(.init(width: proposal.width, height: nil))
        return CGSize(width: proposal.width ?? ideal.width, height: min(ideal.height, proposal.height ?? ideal.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

/// The sentence of the options, under their name.
struct ODSays: View {
    let text: String
    @Environment(\.odPalette) private var palette

    var body: some View {
        Text(text).od(.body).foregroundStyle(palette.ink).accessibilityLabel(text.odSpoken)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, ODSpace.s3 + ODStroke.ring)
    }
}

/// The keys that bring the mouse and the keyboard back.
struct ODTakeBack: View {
    let note: String
    var inset = false
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODRow(label: "take mouse and keyboard back", note: note, inset: inset) {
            Text("⌃⌥⌘ esc").od(.label).foregroundStyle(palette.ink)
                .padding(.horizontal, ODSpace.s2 + ODStroke.hair).padding(.vertical, ODSpace.s1)
                .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.edge, lineWidth: ODStroke.hair) }
                .accessibilityLabel("⌃⌥⌘ esc".odSpoken)
        }
    }
}
