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
                if number > 1 { palette.line.frame(width: 1) }
                Button { page = number } label: {
                    HStack(spacing: 6) {
                        Text("\(number)").od(.note, medium: current)
                        Text(pages[number - 1]).od(.note, medium: current)
                    }
                    .lineLimit(1)
                    .foregroundStyle(current ? palette.ink : palette.muted)
                    .frame(width: textWidth(number) + spare)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .overlay(alignment: .top) { if current { palette.ink.frame(height: 3) } }
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .focused($focus, equals: number)
                .odFocusRing(focus == number, color: palette.focus, radius: 0, offset: -1)
                .accessibilityLabel("\(number) \(pages[number - 1])")
                .accessibilityAddTraits(current ? .isSelected : [])
            }
        }
        .frame(height: 44)
        .padding(.top, 1)
        .overlay(alignment: .top) { palette.ink.frame(height: 1) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("pages")
    }

    /// What the names leave of the sheet, shared equally.
    private var spare: CGFloat {
        let used = (1...pages.count).map(textWidth).reduce(CGFloat(pages.count - 1), +)
        return (440 - used) / CGFloat(pages.count)
    }

    private func textWidth(_ number: Int) -> CGFloat {
        let font = NSFont(name: number == page ? "Geist-Medium" : "Geist-Regular", size: 13) ?? .systemFont(ofSize: 13)
        return ["\(number)", pages[number - 1]].reduce(6) {
            $0 + ($1 as NSString).size(withAttributes: [.font: font]).width
        }
    }
}

/// The head of a page: its number, its name and a mark or a count.
struct ODHead<Mark: View>: View {
    let number: String
    let title: String
    @ViewBuilder let mark: Mark
    @Environment(\.odPalette) private var palette

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            Text(number).od(.chapter)
            Text(title).od(.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            mark.padding(.bottom, 5)
        }
        .foregroundStyle(palette.ink)
        .padding(.bottom, 16)
    }
}

/// The frame of every page: a top strip, an optional notice, the page and the
/// page index. A window keeps its own title bar buttons; the menu bar has none.
struct ODSheet<Plate: View, Notice: View, Page: View>: View {
    var title = "OpenDisplay"
    var inMenuBar = false
    @Binding var page: Int
    let pages: [String]
    @ViewBuilder let plate: Plate
    @ViewBuilder let notice: Notice
    @ViewBuilder let content: Page
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(title).od(inMenuBar ? .label : .note)
                    .foregroundStyle(inMenuBar ? palette.ink : palette.muted)
                    // The space of the three title bar buttons.
                    .padding(.leading, inMenuBar ? 0 : 68)
                Spacer()
                plate
            }
            .padding(.horizontal, 16)
            .frame(height: inMenuBar ? 52 : 44)
            notice.padding(EdgeInsets(top: 12, leading: 16, bottom: 0, trailing: 16))
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 430, alignment: .topLeading)
            ODPageIndex(pages: pages, page: $page)
        }
        .frame(width: 440)
        .background(palette.paper)
    }
}
