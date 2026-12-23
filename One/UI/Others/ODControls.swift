import SwiftUI

/// How to use this mac by touching another device: one container that opens and
/// closes. Nothing for a device without touch controls.
struct ODControls: View {
    let kind: DeviceKind
    @Binding var isOpen: Bool
    /// Inside a card, which has a border of its own.
    var bare = false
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
                        .padding(EdgeInsets(top: 4, leading: bare ? 0 : 12, bottom: 12, trailing: bare ? 0 : 12))
                        .transition(.opacity)
                }
            }
            .padding(bare ? 0 : 1)
            .background { if !bare { palette.panel } }
            .clipShape(RoundedRectangle(cornerRadius: bare ? 0 : 4))
            .overlay {
                if !bare { RoundedRectangle(cornerRadius: 4).strokeBorder(hovers ? palette.ink : palette.edge, lineWidth: 1) }
            }
            .padding(.top, bare ? 1 : 0)
            .overlay(alignment: .top) { if bare { palette.line.frame(height: 1) } }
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

    private func header(_ note: String) -> some View {
        Button { isOpen.toggle() } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("controls").od(.label).foregroundStyle(palette.ink)
                    Text(note).od(.note).foregroundStyle(palette.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 6) {
                    Text(isOpen ? "hide" : "show").od(.label)
                    ODDrawing(12, 12) { $0.line("M2 4l4 4l4 -4") }
                        .frame(width: 12).rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .foregroundStyle(palette.ink)
            }
            .padding(.horizontal, bare ? 0 : 12)
            .frame(height: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(ODFocusable(offset: -3))
        .onHover { hovers = $0 }
        .accessibilityLabel("controls, \(note)")
        .accessibilityValue(isOpen ? "expanded" : "collapsed")
    }

    private func drawings(_ hints: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(ODGesture.Kind.allCases, id: \.self) { ODGesture(kind: $0, onPhone: kind == .iphone) }
            }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(hints, id: \.self) { Text($0).od(.note).foregroundStyle(palette.muted) }
            }
            .padding(.top, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .top) { palette.line.frame(height: 1) }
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
