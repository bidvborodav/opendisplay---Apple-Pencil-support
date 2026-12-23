import SwiftUI

/// The controls of one device, shown only while it is selected.
struct DeviceCard: View {
    let device: DeviceItem
    /// Only a picture that extends has a size of its own.
    let canSize: Bool
    let onSize: (DisplaySize) -> Void
    let onDisconnect: () -> Void
    let onClose: () -> Void
    @State private var showsControls = false
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(device.name).od(.label).foregroundStyle(palette.ink)
                    Text("\(device.state.word), \(via)").od(.note).foregroundStyle(palette.muted)
                }
                Spacer(minLength: 12)
                ODKey("disconnect", action: onDisconnect)
            }
            if canSize {
                VStack(alignment: .leading, spacing: 6) {
                    if let looks = device.looksLike {
                        Text("looks like \(looks)").od(.note).foregroundStyle(palette.muted)
                    }
                    ODKeyGroup(label: "display size", options: DisplaySize.allCases.map { ($0, title($0)) },
                               selection: Binding(get: { device.size }, set: onSize), width: 382)
                }
            }
            if device.state.isLive {
                ODControls(kind: device.kind, isOpen: $showsControls, bare: true).padding(.bottom, -10)
            }
        }
        .padding(EdgeInsets(top: 11, leading: 13, bottom: 11, trailing: 13))
        .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(palette.ink, lineWidth: 1) }
        .padding(.vertical, 12)
        // Escape closes the card wherever the focus is.
        .background {
            Button("", action: onClose).keyboardShortcut(.cancelAction).focusable(false).opacity(0).accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(device.name)
    }

    private var via: String {
        switch device.link {
        case .cable: "on the cable"
        case .usb: "on usb"
        case .wifi: "on wifi"
        }
    }

    private func title(_ size: DisplaySize) -> String {
        switch size {
        case .largerText: "larger text"
        case .default: "default"
        case .moreSpace: "more space"
        case .native: "native"
        }
    }
}
