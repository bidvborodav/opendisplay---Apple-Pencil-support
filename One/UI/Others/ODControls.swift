import SwiftUI

/// How to use this mac by touching another device: one container that opens and
/// closes. Nothing for a device without touch controls.
struct ODControls: View {
    let kind: DeviceKind
    @Binding var isOpen: Bool
    /// Inside the options, which say the rest.
    var bare = false
    /// A row above it has a number: keep its column.
    var inset = false
    @State private var hovers = false
    @State private var foot = Reveal.Target()
    @Environment(\.odPalette) private var palette
    @Environment(\.odTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let device = OtherDevice(kind), !device.hints.isEmpty {
            VStack(spacing: 0) {
                header("how to use this mac from the \(device.name).")
                if isOpen {
                    drawings(device.hints)
                        .padding(EdgeInsets(top: ODSpace.s1, leading: side, bottom: ODSpace.s3, trailing: side))
                        .transition(.opacity)
                }
            }
            .padding(bare ? 0 : ODStroke.hair)
            .background { if !bare { palette.panel } }
            .clipShape(RoundedRectangle(cornerRadius: bare ? ODRadius.none : ODRadius.key))
            .overlay {
                if !bare { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(hovers ? palette.ink : palette.edge, lineWidth: ODStroke.hair) }
            }
            .padding(.top, bare ? ODStroke.hair : 0)
            .overlay(alignment: .top) { if bare { palette.line.frame(height: ODStroke.hair) } }
            // A render cannot draw an AppKit view.
            .background { if theme == nil { Reveal(target: foot) } }
            .animation(reduceMotion ? nil : .od, value: isOpen)
            .task(id: isOpen) {
                guard isOpen else { return }
                // When it has its full height.
                try? await Task.sleep(for: .seconds(reduceMotion ? 0.05 : 0.4))
                if !Task.isCancelled { foot.show(animated: !reduceMotion) }
            }
        }
    }

    private static let arrow: CGFloat = 12
    private var side: CGFloat { bare ? 0 : ODSpace.s3 }

    private func header(_ note: String) -> some View {
        Button { isOpen.toggle() } label: {
            HStack(spacing: ODSpace.s3) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("controls").od(.label).foregroundStyle(palette.ink)
                    if !bare { Text(note).od(.note).foregroundStyle(palette.muted) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: ODSpace.label) {
                    Text(isOpen ? "hide" : "show").od(.label)
                    ODDrawing(12, 12) { $0.line("M2 4l4 4l4 -4") }
                        .frame(width: Self.arrow).rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .foregroundStyle(palette.ink)
            }
            .padding(.horizontal, side)
            .padding(.leading, inset ? ODSize.callout + ODSpace.s3 : 0)
            .frame(height: (bare ? ODSize.optionsRow : ODSize.row) - ODStroke.hair)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(ODFocusable(offset: -3))
        .onHover { hovers = $0 }
        .accessibilityLabel("controls, \(note)")
        .accessibilityValue(isOpen ? "expanded" : "collapsed")
    }

    private func drawings(_ hints: [String]) -> some View {
        VStack(alignment: .leading, spacing: ODSpace.s3) {
            HStack(alignment: .top, spacing: ODSpace.s3) {
                ForEach(ODGesture.Kind.allCases, id: \.self) { ODGesture(kind: $0, onPhone: kind == .iphone) }
            }
            VStack(alignment: .leading, spacing: ODSpace.s1) {
                ForEach(hints, id: \.self) { Text($0).od(.note).foregroundStyle(palette.muted) }
            }
            .padding(.top, ODSpace.s2 + ODStroke.hair)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) { palette.line.frame(height: ODStroke.hair) }
        }
    }
}

/// Scrolls the window's page just far enough to show all of the view it is behind.
private struct Reveal: NSViewRepresentable {
    final class Target {
        weak var view: NSView?

        @MainActor func show(animated: Bool) {
            guard let view else { return }
            NSAnimationContext.runAnimationGroup {
                $0.duration = animated ? 0.25 : 0
                $0.allowsImplicitAnimation = animated
                view.scrollToVisible(view.bounds)
            }
        }
    }

    let target: Target

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        target.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { target.view = view }
}
