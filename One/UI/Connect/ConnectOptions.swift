import SwiftUI

/// The options of the mac that sends: how all screens behave.
struct MacOptions: View {
    @Binding var mode: CaptureMode
    @Binding var quality: StreamQuality
    let recording: PermissionWords?
    /// There is a screen to arrange.
    let canArrange: Bool
    let numbers: [MapNumber.Part: MapNumber]
    let hasEscape: Bool
    @Binding var active: Int?
    let hide: () -> Void
    let act: (ConnectPage.Action) -> Void

    var body: some View {
        let inset = !numbers.isEmpty
        ODOptions(title: "this mac", hasEscape: hasEscape, onHide: hide) {} content: {
            if let recording { PermissionRow(isNext: false, words: recording, inset: inset) { act(.permission($0)) } }
            row(.mode, "mode", inset) {
                ODKeyGroup(label: "mode", options: [(.extend, "extend"), (.mirror, "mirror")], selection: $mode)
            }
            row(.quality, "quality", inset) {
                ODKeyGroup(label: "quality", options: [(.best, "best"), (.balanced, "balanced"), (.fast, "fast")], selection: $quality)
                    .accessibilityHint(quality.note)
            }
            .help(quality.note)
            ODRow(label: "displays", inset: inset) {
                ODKey("arrange…") { act(.arrange) }.disabled(!canArrange).accessibilityLabel("arrange displays…")
            }
        }
    }

    private func row(_ part: MapNumber.Part, _ label: String, _ inset: Bool, @ViewBuilder control: () -> some View) -> some View {
        let number = numbers[part]?.number
        return ODRow(number: number, label: label, active: number != nil && active == number, inset: inset, onActive: { active = number }, control: control)
    }
}

/// The options of one device, or the way out when it failed.
struct DeviceOptions: View {
    let device: DeviceItem
    /// Only a picture that extends has a size of its own.
    let extends: Bool
    /// Of the display size, when the drawing has it too.
    let number: Int?
    let hasEscape: Bool
    @Binding var showsControls: Bool
    @Binding var active: Int?
    let hide: () -> Void
    let act: (ConnectPage.Action) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODOptions(title: device.name, hasEscape: hasEscape, onHide: hide) {
            if device.state != .failed { ODKey("disconnect") { leave() }.accessibilityLabel("disconnect \(device.name)") }
        } content: {
            if let says = device.says { ODSays(text: says) }
            if device.state == .sharing { ODTakeBack(note: "they are on it now.", inset: number != nil) }
            if device.state == .failed { wayOut }
            if device.state.isLive {
                if extends { size }
                ODControls(kind: device.kind, isOpen: $showsControls, bare: true, inset: number != nil)
            }
        }
    }

    private func leave() {
        hide()
        act(.disconnect(device))
    }

    private var wayOut: some View {
        HStack(spacing: ODSpace.s3) {
            if device.trouble == .appNotOpened { ODKey("get the app") { hide(); act(.openOtherDevices(device.kind)) } }
            Spacer(minLength: 0)
            ODKey("dismiss") { leave() }.accessibilityLabel("dismiss \(device.name)")
            ODKey("try again", kind: .press) { hide(); act(.connect(device)) }.accessibilityLabel("try \(device.name) again")
        }
        .frame(minHeight: ODSize.row)
        .padding(.top, ODStroke.hair)
        .overlay(alignment: .top) { palette.line.frame(height: ODStroke.hair) }
    }

    private var size: some View {
        ODRow(number: number, label: "display size", active: number != nil && active == number, stacked: true,
              onActive: { active = number }) {
            ODKeyGroup(label: "display size", options: DisplaySize.allCases.map { ($0, title($0)) },
                       selection: Binding { device.size } set: { act(.resize(device, $0)) }, width: ODSize.pageWidth)
        }
        .overlay(alignment: .topTrailing) {
            if let looks = device.looksLike { Text("looks like \(looks)").od(.note).foregroundStyle(palette.muted).padding(.top, ODSpace.s3) }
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
