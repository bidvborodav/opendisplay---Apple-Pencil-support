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
                    .foregroundStyle(current ? palette.ink : palette.muted)
                    .frame(width: textWidth(number) + spare)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .overlay(alignment: .top) { if current { palette.ink.frame(height: ODStroke.mark) } }
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .focused($focus, equals: number)
                .odFocusRing(focus == number, color: palette.focus, radius: ODRadius.none, offset: -ODStroke.hair)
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
        ["\(number)", pages[number - 1]].reduce(ODSpace.label) { $0 + odTextWidth($1, size: 13, medium: number == page) }
    }
}

/// The head of a page: its number, its name and a mark or a count.
struct ODHead<Mark: View>: View {
    let number: String
    let title: String
    @ViewBuilder let mark: Mark
    @Environment(\.odPalette) private var palette

    var body: some View {
        HStack(alignment: .bottom, spacing: ODSpace.s3) {
            Text(number).od(number.contains(".") ? .subchapter : .chapter)
            Text(title).od(.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            mark
        }
        .foregroundStyle(palette.ink)
        .padding(.bottom, ODSpace.s4)
        .preference(key: ODPageNumber.self, value: number)
    }
}

/// Tells the sheet which page is open, 1.1 too.
private struct ODPageNumber: PreferenceKey {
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
private struct ODThinScroller: NSViewRepresentable {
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
            notice.padding(EdgeInsets(top: ODSpace.s3, leading: ODSpace.s4, bottom: 0, trailing: ODSpace.s4))
            if whole {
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
                        .onPreferenceChange(ODPageNumber.self) { _ in scroll.scrollTo("page", anchor: .top) }
                }
            }
        }
        .frame(width: ODSize.sheetWidth)
        .background(palette.paper)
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
