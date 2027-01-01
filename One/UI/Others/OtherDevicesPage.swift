import SwiftUI

/// Behind page 1: leads to the download on a device that is not a Mac, and explains its controls.
struct OtherDevicesPage: View {
    @State var kind: DeviceKind = .ipad
    /// The controls are open. They stay as they are when the device changes.
    @State var showsControls = false
    /// A question above the page wants Escape for itself.
    var hasEscape = true
    let onBack: () -> Void
    @State private var copied = false
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODHead(title: "other devices") {
                ODKey("back", action: onBack).accessibilityLabel("back to page 1")
                    .keyboardShortcut(hasEscape ? .cancelAction : nil)
            }
            ODKeyGroup(label: "receiver",
                       options: [(.ipad, "ipad"), (.iphone, "iphone"), (.android, "android"), (.pc, "pc")],
                       selection: $kind, width: ODSize.pageWidth, equal: true)
                .padding(.bottom, ODSpace.s3)
                .onChange(of: kind) { copied = false }
            if let device = OtherDevice(kind) { rows(device) }
        }
    }

    @ViewBuilder private func rows(_ device: OtherDevice) -> some View {
        Group {
            if let code = device.code {
                CodeArt(code: code).accessibilityLabel("code for OpenDisplay in the \(device.store)")
            } else {
                Text(device.store).od(.lead).foregroundStyle(palette.ink).textSelection(.enabled)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: ODSize.figure)
        .background(palette.panel, in: RoundedRectangle(cornerRadius: ODRadius.key))
        Text((device.code == nil ? "open this address on the PC to get the receiver."
                                 : "scan this with the \(device.name) to get OpenDisplay.")
             + " it can only be a screen for this mac.")
            .od(.body).foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, minHeight: ODSize.sentence, alignment: .topLeading)
            .padding(.vertical, ODSpace.s3)
        ODRow(label: device.code == nil ? "download" : device.store, note: device.needs) {
            ODKey(copied ? "copied" : "copy link") {
                NSPasteboard.general.clearContents()
                copied = NSPasteboard.general.setString(device.address, forType: .string)
            }
        }
        ODControls(kind: kind, isOpen: $showsControls)
    }
}

/// Black on white in every theme, so that a camera can read it.
private struct CodeArt: View {
    private static let side: CGFloat = 166
    let code: OtherDevice.Code

    var body: some View {
        Canvas { context, space in
            let scale = space.width / code.box
            // Soft edges would leave thin lines between the rows.
            context.fill(Path(CGRect(origin: .zero, size: space)), with: .color(.white))
            context.fill(Path(svg: code.path).strokedPath(StrokeStyle(lineWidth: ODStroke.hair))
                .applying(.init(scaleX: scale, y: scale)), with: .color(.black), style: FillStyle(antialiased: false))
        }
        .frame(width: Self.side, height: Self.side)
        .accessibilityElement()
        .accessibilityAddTraits(.isImage)
    }
}
