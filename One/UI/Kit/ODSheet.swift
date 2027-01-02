import SwiftUI

/// The numbered pages at the foot of a sheet.
struct ODPageIndex: View {
    let pages: [String]
    /// From 1.
    @Binding var page: Int
    @FocusState private var focus: Int?
    @Environment(\.odPalette) private var palette

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1...pages.count, id: \.self) { number in
                let current = number == page
                if number > 1 { palette.line.frame(width: ODStroke.hair) }
                Button { page = number } label: {
                    HStack(spacing: ODSpace.label) {
                        Text("\(number)").od(.note, medium: current)
                        Text(pages[number - 1]).od(.note, medium: current)
                    }
                    .lineLimit(1)
                    .foregroundStyle(current ? palette.paper : palette.muted)
                    .frame(width: textWidth(number) + spare)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .background { if current { palette.ink } }
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .focused($focus, equals: number)
                .odFocusRing(focus == number, color: current ? palette.focusOnInk : palette.focus,
                             radius: ODRadius.none, offset: -ODStroke.mark)
                .help("⌘\(number)")
                .accessibilityLabel("\(number) \(pages[number - 1])")
                .accessibilityAddTraits(current ? .isSelected : [])
            }
        }
        .frame(height: ODSize.tabs)
        .padding(.top, ODStroke.hair)
        .overlay(alignment: .top) { palette.ink.frame(height: ODStroke.hair) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("pages")
    }

    /// What the names leave of the sheet, shared equally.
    private var spare: CGFloat {
        let used = (1...pages.count).map(textWidth).reduce(CGFloat(pages.count - 1), +)
        return (ODSize.sheetWidth - used) / CGFloat(pages.count)
    }

    private func textWidth(_ number: Int) -> CGFloat {
        ["\(number)", pages[number - 1]].reduce(ODSpace.label) { $0 + odTextWidth($1, .note, medium: number == page) }
    }
}

/// The head of a page that no tab names: page 0, and a page behind another.
struct ODHead<Mark: View>: View {
    let title: String
    @ViewBuilder let mark: Mark
    @Environment(\.odPalette) private var palette

    var body: some View {
        HStack(alignment: .bottom, spacing: ODSpace.s3) {
            Text(title).od(.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            mark
        }
        .foregroundStyle(palette.ink)
        .padding(.bottom, ODSpace.s4)
        .preference(key: ODPageTitle.self, value: title)
    }
}

/// The head of a page with a tab. The tab says the name, so only VoiceOver gets it here, with what else the page only draws.
struct ODTabHead: View {
    private let title: String, spoken: String?

    init(_ title: String, spoken: String? = nil) { (self.title, self.spoken) = (title, spoken) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            hidden(title).accessibilityAddTraits(.isHeader)
            if let spoken { hidden(spoken) }
        }
        .preference(key: ODPageTitle.self, value: title)
    }

    /// There, and without a place. VoiceOver leaves out a text with no size, or one that is transparent as a whole.
    private func hidden(_ text: String) -> some View {
        Text(text).foregroundStyle(.clear).lineLimit(1)
            .frame(width: ODStroke.hair, height: ODStroke.hair).clipped()
            .padding(.bottom, -ODStroke.hair)
    }
}

/// Tells the sheet which page is open, also one behind another.
private struct ODPageTitle: PreferenceKey {
    static let defaultValue = ""
    static func reduce(value: inout String, nextValue: () -> String) { value += nextValue() }
}

/// The page is no longer at its top.
private struct ODScrolled: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

private struct ODWholeSheetKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Shows a page at its full height, for a picture of it. A picture cannot scroll.
    var odWholeSheet: Bool {
        get { self[ODWholeSheetKey.self] }
        set { self[ODWholeSheetKey.self] = newValue }
    }
}

/// A scroll bar that takes no width, with a mouse too: the page needs all 440 pt.
struct ODThinScroller: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { Finder() }
    func updateNSView(_ view: NSView, context: Context) {}

    private final class Finder: NSView {
        override func viewDidMoveToWindow() { enclosingScrollView?.scrollerStyle = .overlay }
    }
}

/// The frame of every page: a top strip, an optional notice, the page and the
/// page index. Only the page scrolls, behind the index. A window keeps its own title bar buttons; the menu bar has none.
struct ODSheet<Plate: View, Notice: View, Page: View>: View {
    var title = "OpenDisplay"
    var inMenuBar = false
    /// The page is one drawing: no margins, it fills the page, and nothing scrolls.
    var isDrawing = false
    @Binding var page: Int
    /// None on page 0, which has no page index.
    let pages: [String]
    @ViewBuilder let plate: Plate
    @ViewBuilder let notice: Notice
    @ViewBuilder let content: Page
    @Environment(\.odPalette) private var palette
    @Environment(\.odWholeSheet) private var whole
    @State private var scrolled = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ODSpace.s2) {
                Text(title).od(inMenuBar ? .label : .note)
                    .lineLimit(1)
                    .foregroundStyle(inMenuBar ? palette.ink : palette.muted)
                    // The space of the three title bar buttons.
                    .padding(.leading, inMenuBar ? 0 : ODSize.windowButtons)
                // The open mode plate leaves the title just its own width.
                Spacer(minLength: 0)
                plate
            }
            .padding(.horizontal, ODSpace.s4)
            .frame(height: ODSize.strip)
            if !isDrawing { noticeSlot }
            if isDrawing {
                ZStack(alignment: .top) { content }
                    .frame(maxWidth: .infinity, minHeight: whole ? ODSize.drawingPage : 0, maxHeight: whole ? ODSize.drawingPage : .infinity, alignment: .top)
                    .overlay(alignment: .top) { palette.line.frame(height: ODStroke.hair) }
                    // Over the drawing: pushed down, the map would run into the keys at its foot.
                    .overlay(alignment: .top) { noticeSlot }
                    .focusSection()
                index.focusSection()
            } else if whole {
                sheetPage
                index
            } else {
                ScrollViewReader { scroll in
                    ScrollView {
                        sheetPage.id("page").background { ODThinScroller() }.background {
                            GeometryReader {
                                Color.clear.preference(key: ODScrolled.self, value: $0.frame(in: .named("sheet")).minY < 0)
                            }
                        }
                    }
                        .coordinateSpace(name: "sheet")
                        .onPreferenceChange(ODScrolled.self) { scrolled = $0 }
                        // Rows that go under the strip end at a line.
                        .overlay(alignment: .top) { if scrolled { palette.line.frame(height: ODStroke.hair) } }
                        .scrollBounceBehavior(.basedOnSize)
                        // Tab goes by position, and hidden rows lie under the index: keep the two apart.
                        .focusSection()
                        .safeAreaInset(edge: .bottom, spacing: 0) { index.focusSection() }
                        .onPreferenceChange(ODPageTitle.self) { _ in scroll.scrollTo("page", anchor: .top) }
                }
            }
        }
        .frame(width: ODSize.sheetWidth)
        // A render cannot draw an AppKit view.
        .background { if !whole { ODPageKeys(count: pages.count) { page = $0 } } }
        .background(palette.paper)
    }

    private var noticeSlot: some View {
        notice.background(palette.paper, in: RoundedRectangle(cornerRadius: ODRadius.key))
            // Below too: rows that scroll end at a line under it, clear of its focus ring.
            .padding(.vertical, ODSpace.s3).padding(.horizontal, ODSpace.s4)
    }

    private var sheetPage: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(ODSpace.s4)
            .frame(maxWidth: .infinity, minHeight: ODSize.pageHeight, alignment: .topLeading)
    }

    @ViewBuilder private var index: some View {
        if !pages.isEmpty { ODPageIndex(pages: pages, page: $page).background(palette.paper) }
    }
}
