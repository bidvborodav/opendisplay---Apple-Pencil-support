#if DEBUG
import SwiftUI

/// Page 1.1 with its drawings closed and open, to choose one. Goes away with the choice.
private struct CompareControls: View {
    @State private var opens = false

    var body: some View {
        VStack(spacing: 8) {
            Picker("the three drawings start", selection: $opens) {
                Text("closed").tag(false)
                Text("open").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            ConnectDemo(devices: ConnectDemo.near, others: .ipad, showsControls: opens).id(opens)
        }
    }
}

/// Page 1 with sample devices that answer a press, to compare and to test.
struct ConnectDemo: View {
    @State var devices: [DeviceItem]
    @State var selected: String?
    @State var dismissed: String?
    /// These come near one after the other.
    var arriving: [DeviceItem] = []
    /// Page 1.1 is open, about this device.
    @State var others: DeviceKind?
    var showsControls = false
    @State private var page = 1
    @State private var opened = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: ["connect", "picture", "permissions", "app"]) {
            Text(opened).od(.note).foregroundStyle(palette.muted)
        } notice: {} content: {
            if let others {
                OtherDevicesPage(kind: others, showsControls: showsControls) { self.others = nil }
            } else { connectPage }
        }
        .task {
            for device in arriving {
                guard (try? await Task.sleep(for: .seconds(2.5))) != nil else { return }
                devices.append(device)
            }
        }
    }

    private var connectPage: some View {
        ConnectPage(devices: devices, selected: $selected, dismissed: $dismissed) { device in
            change(device.id) { $0.state = .starting }
            Task {
                try await Task.sleep(for: .seconds(1.4))
                change(device.id) { if $0.state == .starting { ($0.state, $0.trouble) = (.extending, nil) } }
            }
        } disconnect: { device in
            change(device.id) { ($0.state, $0.trouble) = (.ready, nil) }
        } setSize: { device, size in
            let looks: [DisplaySize: String] = [.largerText: "1210 × 760", .moreSpace: "1890 × 1188", .native: "3024 × 1900"]
            change(device.id) { ($0.size, $0.looksLike) = (size, looks[size] ?? "1512 × 950") }
        } openPermissions: { opened = "opened permissions" } openOtherDevices: { others = $0 ?? .ipad }
    }

    private func change(_ id: String, _ edit: (inout DeviceItem) -> Void) {
        if let at = devices.firstIndex(where: { $0.id == id }) { edit(&devices[at]) }
    }

    fileprivate static let near = [
        DeviceItem(id: "mac", name: "Spare Mac", kind: .mac, link: .cable, state: .ready),
        DeviceItem(id: "ipad", name: "Studio iPad", kind: .ipad, link: .usb, state: .ready),
        DeviceItem(id: "iphone", name: "iPhone", kind: .iphone, link: .wifi, state: .ready),
        DeviceItem(id: "imac", name: "Old iMac", kind: .mac, link: .wifi, state: .ready),
        DeviceItem(id: "android", name: "Tablet", kind: .android, link: .wifi, state: .ready),
        DeviceItem(id: "pc", name: "Desk PC", kind: .pc, link: .wifi, state: .ready),
        DeviceItem(id: "ipad2", name: "Kitchen iPad", kind: .ipad, link: .wifi, state: .ready),
    ]

    /// `lead` in `state`, the second one extending, the rest ready: the manual's own sample.
    private static func sample(_ count: Int, _ state: TransmitterState = .ready, lead: String = "mac",
                               link: DeviceLink? = nil, trouble: TroubleKind? = nil) -> [DeviceItem] {
        var devices = Array((near.filter { $0.id == lead } + near.filter { $0.id != lead }).prefix(count))
        if count > 0 { (devices[0].state, devices[0].trouble, devices[0].link) = (state, trouble, link ?? devices[0].link) }
        if count > 1 { devices[1].state = .extending }
        for i in devices.indices { devices[i].looksLike = "1512 × 950" }
        return devices
    }

    @MainActor static var views: [String: () -> AnyView] {
        var all: [String: ConnectDemo] = [
            "connect": ConnectDemo(devices: sample(3, .failed, lead: "android", link: .usb, trouble: .appNotOpened)),
            "connect-arriving": ConnectDemo(devices: [], arriving: near),
            "connect-card": ConnectDemo(devices: sample(1, .extending), selected: "mac"),
            "connect-card-many": ConnectDemo(devices: sample(5, .asleep), selected: "mac"),
            "connect-noapp": ConnectDemo(devices: sample(1, .failed, lead: "android", link: .usb, trouble: .appNotOpened)),
            "connect-dismissed": ConnectDemo(devices: sample(1), dismissed: "mac"),
            "connect-long-names": ConnectDemo(devices: sample(3, .denied).map {
                var d = $0; d.name = "Alexandra's \(d.name) in the studio"; return d
            }),
            "connect-below": ConnectDemo(devices: sample(3).map { var d = $0; if d.id == "mac" { (d.side, d.state) = (.below, .extending) }; return d }),
        ]
        for count in [0, 2, 5, 7] { all["connect-\(count)"] = ConnectDemo(devices: sample(count)) }
        for state in TransmitterState.allCases {
            for link in [DeviceLink.cable, .wifi] {
                let name = "\(state)" + (link == .wifi ? "-wifi" : "")
                all["connect-1-\(name)"] = ConnectDemo(devices: sample(1, state, lead: state == .checkDevice ? "ipad" : "mac", link: link))
                all["connect-3-\(name)"] = ConnectDemo(devices: sample(3, state, lead: state == .checkDevice ? "ipad" : "mac", link: link))
            }
        }
        for kind in ["ipad", "iphone", "android", "pc"] {
            all["connect-1-\(kind)"] = ConnectDemo(devices: sample(1, .extending, lead: kind))
        }
        for (name, kind) in [("ipad", DeviceKind.ipad), ("iphone", .iphone), ("android", .android), ("pc", .pc)] {
            all["others-\(name)"] = ConnectDemo(devices: sample(3), others: kind)
            all["others-\(name)-open"] = ConnectDemo(devices: sample(3), others: kind, showsControls: true)
        }
        return all.mapValues { demo in { AnyView(demo) } }
            .merging(["others-compare": { AnyView(CompareControls()) }]) { old, _ in old }
    }
}
#endif
