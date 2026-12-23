import SwiftUI

/// Page 1.1: leads to the download on a device that is not a Mac, and explains its controls.
struct OtherDevicesPage: View {
    @State var kind: DeviceKind = .ipad
    /// The three touch drawings are open.
    @State var showsControls = false
    let onBack: () -> Void
    @State private var copied = false
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: "1.1", title: "not on mac?") {}
            ODKeyGroup(label: "receiver",
                       options: [(.ipad, "ipad"), (.iphone, "iphone"), (.android, "android"), (.pc, "pc")],
                       selection: $kind, width: 408, equal: true)
                .padding(.bottom, 12)
                .onChange(of: kind) { copied = false }
            if let device = OtherDevice(kind) { rows(device) }
            ODRow(label: "back to page 1") { ODKey("back", action: onBack) }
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
        .frame(height: 190)
        .background(palette.panel)
        Text((device.code == nil ? "open this address on the PC to get the receiver."
                                 : "scan this with the \(device.name) to get OpenDisplay.")
             + " it can only be a screen for this mac.")
            .od(.body).foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            .padding(.vertical, 12)
        ODRow(label: device.code == nil ? "download" : device.store, note: device.needs) {
            ODKey(copied ? "copied" : "copy link") {
                NSPasteboard.general.clearContents()
                copied = NSPasteboard.general.setString(device.address, forType: .string)
            }
        }
        if let extra = device.extra {
            ODRow(label: "controls", note: "how to use this mac from the \(device.name).", stacked: showsControls) {
                if showsControls {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 8) {
                            ForEach(ODGesture.Kind.allCases, id: \.self) { ODGesture(kind: $0) }
                        }
                        Text(extra).od(.note).foregroundStyle(palette.muted)
                    }
                } else {
                    ODKey("show") { showsControls = true }.accessibilityLabel("show controls")
                }
            }
        }
    }
}

/// Black on white in every theme, so that a camera can read it.
private struct CodeArt: View {
    let code: OtherDevice.Code

    var body: some View {
        Canvas { context, space in
            let scale = space.width / code.box
            // Soft edges would leave thin lines between the rows.
            context.fill(Path(CGRect(origin: .zero, size: space)), with: .color(.white))
            context.fill(Path(svg: code.path).strokedPath(StrokeStyle(lineWidth: 1))
                .applying(.init(scaleX: scale, y: scale)), with: .color(.black), style: FillStyle(antialiased: false))
        }
        .frame(width: 166, height: 166)
        .accessibilityElement()
        .accessibilityAddTraits(.isImage)
    }
}
