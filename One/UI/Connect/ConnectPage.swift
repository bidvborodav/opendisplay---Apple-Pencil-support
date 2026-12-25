import SwiftUI

/// Page 1: the map, one line of help or one card, and the way to "not on mac?".
struct ConnectPage: View {
    let devices: [DeviceItem]
    /// Each screen adds space. When it copies this mac, it has no size of its own.
    var extends = true
    /// The device whose card is open, and the one last let go. The sheet keeps
    /// both, so they survive a visit to another page.
    @Binding var selected: String?
    @Binding var dismissed: String?
    /// Connects, tries a failed device again, and helps with a missing permission.
    let connect: (DeviceItem) -> Void
    let disconnect: (DeviceItem) -> Void
    let setSize: (DeviceItem, DisplaySize) -> Void
    /// With the kind of the device that has no app yet.
    let openOtherDevices: (DeviceKind?) -> Void
    @Environment(\.odPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let near = devices.filter { $0.state != .idle }
        let help = ConnectHelp(near, dismissed: dismissed)
        let open = near.first { $0.id == selected && !$0.state.waitsForPress }
        let others = { openOtherDevices(help.device?.trouble == .appNotOpened ? help.device?.kind : nil) }
        VStack(alignment: .leading, spacing: 0) {
            ODTabHead("connect", spoken: ConnectHelp.count(near))
            DeviceMap(devices: near, selected: open?.id,
                      hint: help.device.flatMap { $0.state.waitsForPress && $0.trouble != .reopen ? $0.id : nil }, onPress: press)
            if let open {
                DeviceCard(device: open, canSize: extends && open.state.isLive, onSize: { setSize(open, $0) },
                           onDisconnect: { selected = nil; disconnect(open) }, onClose: { selected = nil })
                    .id(open.id)
                    .transition(.opacity)
            } else {
                HelpLine(help: help, openOtherDevices: others, reopen: connect) {
                    dismissed = $0.id
                    disconnect($0)
                }
                .transition(.opacity)
            }
            OtherDevicesRow(action: others)
        }
        .animation(reduceMotion ? nil : .od, value: open?.id)
        // A new device takes the line over.
        .onChange(of: near.count) { old, new in if new > old { dismissed = nil } }
    }

    private func press(_ device: DeviceItem) {
        switch device.state {
        case .ready, .failed, .denied:
            (selected, dismissed) = (nil, nil)
            connect(device)
        default: selected = selected == device.id ? nil : device.id
        }
    }
}

private struct HelpLine: View {
    let help: ConnectHelp
    let openOtherDevices: () -> Void
    let reopen: (DeviceItem) -> Void
    let dismiss: (DeviceItem) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        let device = help.device, getsApp = device?.trouble == .appNotOpened && device?.state == .failed
        // Two keys do not fit beside the sentence.
        let layout = getsApp ? AnyLayout(VStackLayout(alignment: .leading, spacing: ODSpace.s2))
                             : AnyLayout(HStackLayout(alignment: .top, spacing: ODSpace.s3))
        VStack(alignment: .leading, spacing: ODSpace.s1) {
            layout {
                Text(help.text ?? "").od(.body).foregroundStyle(palette.ink)
                    .accessibilityLabel(help.text?.odSpoken ?? "")
                    .accessibilityHidden(help.text == nil)
                    .frame(maxWidth: .infinity, minHeight: help.isDismissed ? 0 : ODSize.sentence, alignment: .topLeading)
                if let device, device.trouble == .reopen {
                    ODKey("reopen", kind: .press) { reopen(device) }
                }
                if let device, device.state == .failed {
                    HStack(spacing: ODSpace.s2) {
                        if getsApp { ODKey("get the app", action: openOtherDevices) }
                        ODKey("dismiss") { dismiss(device) }.accessibilityLabel("dismiss \(device.name)")
                    }
                }
            }
            if help.isDismissed {
                Text("it will not connect by itself until you press it.").od(.note).foregroundStyle(palette.muted)
            }
        }
        .padding(.vertical, ODSpace.s3)
    }
}

private struct OtherDevicesRow: View {
    private static let arrow: CGFloat = 12
    let action: () -> Void
    @State private var hovers = false
    @Environment(\.odPalette) private var palette

    var body: some View {
        Button(action: action) {
            HStack(spacing: ODSpace.s3) {
                Text("not on mac?").underline(hovers).od(.label)
                Spacer(minLength: 0)
                ODDrawing(Self.arrow, Self.arrow) { $0.line("M4 2l4 4l-4 4") }.frame(width: Self.arrow)
            }
            .foregroundStyle(palette.ink)
            .frame(height: ODSize.tabs)
            .padding(.top, ODStroke.hair)
            .overlay(alignment: .top) { palette.line.frame(height: ODStroke.hair) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .modifier(ODFocusable(radius: ODRadius.none))
        .onHover { hovers = $0 }
        .accessibilityLabel("not on mac? get the app on another device")
    }
}
