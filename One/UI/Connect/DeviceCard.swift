import SwiftUI

/// The controls of one device, shown only while it is selected.
struct DeviceCard: View {
    private static let gap: CGFloat = 10
    private static let inset = CGSize(width: ODSpace.s3 + ODStroke.hair, height: gap + ODStroke.hair)
    let device: DeviceItem
    /// Only a picture that extends has a size of its own.
    let canSize: Bool
    let onSize: (DisplaySize) -> Void
    let onDisconnect: () -> Void
    let onClose: () -> Void
    @State private var showsControls = false
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(device.name).od(.label).foregroundStyle(palette.ink)
                    Text("\(device.state.word), \(via)").od(.note).foregroundStyle(palette.muted)
                }
                Spacer(minLength: 12)
                ODKey("disconnect", action: onDisconnect)
            }
            if canSize {
                VStack(alignment: .leading, spacing: ODSpace.label) {
                    if let looks = device.looksLike {
                        Text("looks like \(looks)").od(.note).foregroundStyle(palette.muted)
                    }
                    ODKeyGroup(label: "display size", options: DisplaySize.allCases.map { ($0, title($0)) },
                               selection: Binding(get: { device.size }, set: onSize), width: ODSize.pageWidth - 2 * Self.inset.width)
                }
            }
            if device.state.isLive {
                ODControls(kind: device.kind, isOpen: $showsControls, bare: true).padding(.bottom, -Self.gap)
            }
        }
        .padding(EdgeInsets(top: Self.inset.height, leading: Self.inset.width, bottom: Self.inset.height, trailing: Self.inset.width))
        .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.ink, lineWidth: ODStroke.hair) }
        .padding(.vertical, ODSpace.s3)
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
