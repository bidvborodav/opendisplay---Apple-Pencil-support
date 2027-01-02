#if DEBUG
import SwiftUI

/// Page 1 with sample devices that answer a press, to compare and to test.
struct ConnectDemo: View {
    @State var devices: [DeviceItem]
    @State var picked: MapPick?
    /// These come near one after the other.
    var arriving: [DeviceItem] = []
    /// The first device changes by itself after this many seconds.
    var turns: (to: TransmitterState, after: Double)?
    /// Page 1.1 is open, about this device.
    @State var others: DeviceKind?
    /// The question before a switch stands over the page.
    @State var wanted: AppMode?
    var showsControls = false
    @State var mode = CaptureMode.extend
    @State private var quality = StreamQuality.best
    @State private var page = 1
    @State private var opened = ""
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(isDrawing: page == 1 && others == nil, page: $page, pages: TransmitterPage.names) {
            Text(opened).od(.note).foregroundStyle(palette.muted)
        } notice: {
            if let wanted { ModeNotice(wanted: wanted) { self.wanted = nil } go: { self.wanted = nil } }
        } content: {
            if let others {
                OtherDevicesPage(kind: others, showsControls: showsControls) { self.others = nil }
            } else if page == 1 { connectPage }
        }
        .onChange(of: page) { (picked, others) = (nil, nil) }
        .task {
            if let turns, (try? await Task.sleep(for: .seconds(turns.after))) != nil { devices[0].state = turns.to }
            for device in arriving {
                guard (try? await Task.sleep(for: .seconds(2.5))) != nil else { return }
                devices.append(device)
            }
        }
    }

    private var connectPage: some View {
        let block = devices.first { $0.state == .denied }
        let recording = block.map {
            PermissionWords(.screenRecording, $0.trouble == .reopen ? .relaunch : .missing, tried: $0.trouble == .notRecognised,
                            os: .init(majorVersion: 26, minorVersion: 0, patchVersion: 0), appName: "OpenDisplay")
        }
        return ConnectPage(devices: devices, mode: $mode, quality: $quality, recording: recording, picked: $picked, showsControls: showsControls) { act($0) }
    }

    private func act(_ action: ConnectPage.Action) {
        switch action {
        case .connect(let device):
            if device.state == .denied { return opened = "pressed \(device.name)" }
            change(device.id) { $0.state = .starting }
            Task {
                try await Task.sleep(for: .seconds(1.4))
                change(device.id) { if $0.state == .starting { ($0.state, $0.trouble) = (.extending, nil) } }
            }
        case .disconnect(let device): change(device.id) { ($0.state, $0.trouble) = (.ready, nil) }
        case .resize(let device, let size):
            let looks: [DisplaySize: String] = [.largerText: "1210 × 760", .moreSpace: "1890 × 1188", .native: "3024 × 1900"]
            change(device.id) { ($0.size, $0.looksLike) = (size, looks[size] ?? "1512 × 950") }
        case .openOtherDevices(let kind): others = kind ?? .ipad
        case .arrange: opened = "opened displays"
        case .permission(let key): opened = "pressed \(key.rawValue)"
        }
    }

    private func change(_ id: String, _ edit: (inout DeviceItem) -> Void) {
        if let at = devices.firstIndex(where: { $0.id == id }) { edit(&devices[at]) }
    }

    private static let near = [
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

    private static func below(_ state: TransmitterState) -> [DeviceItem] {
        sample(3, state).map { var device = $0; if device.id == "mac" { device.side = .below }; return device }
    }

    @MainActor static var views: [String: () -> AnyView] {
        var all: [String: ConnectDemo] = [
            "connect": ConnectDemo(devices: sample(3, .failed, lead: "android", link: .usb, trouble: .appNotOpened)),
            "connect-arriving": ConnectDemo(devices: [], arriving: near),
            "connect-device": ConnectDemo(devices: sample(1, .extending), picked: .device("mac")),
            "connect-device-ipad": ConnectDemo(devices: sample(1, .extending, lead: "ipad"), picked: .device("ipad")),
            "connect-device-controls": ConnectDemo(devices: sample(1, .extending, lead: "ipad"), picked: .device("ipad"), showsControls: true),
            "connect-device-many": ConnectDemo(devices: sample(5, .extending), picked: .device("mac")),
            "connect-device-failed": ConnectDemo(devices: sample(1, .failed), picked: .device("mac")),
            "connect-device-noapp": ConnectDemo(devices: sample(3, .failed, lead: "android", link: .usb, trouble: .appNotOpened), picked: .device("android")),
            "connect-device-sharing": ConnectDemo(devices: sample(1, .sharing), picked: .device("mac")),
            "connect-device-leaves": ConnectDemo(devices: sample(1, .extending), picked: .device("mac"), turns: (.ready, 4)),
            "connect-mac": ConnectDemo(devices: sample(1, .extending), picked: .me),
            "connect-mac-none": ConnectDemo(devices: [], picked: .me),
            "connect-mac-ready": ConnectDemo(devices: sample(1), picked: .me),
            "connect-mac-wifi": ConnectDemo(devices: sample(1, .extending, link: .wifi), picked: .me),
            "connect-mac-mirror": ConnectDemo(devices: sample(1, .mirroring), picked: .me, mode: .mirror),
            "connect-mac-many": ConnectDemo(devices: sample(5, .extending), picked: .me),
            "connect-mac-denied": ConnectDemo(devices: sample(1, .denied), picked: .me),
            "connect-mac-denied-many": ConnectDemo(devices: sample(3, .denied), picked: .me),
            "connect-mac-reopen": ConnectDemo(devices: sample(1, .denied, trouble: .reopen), picked: .me),
            "connect-cables": ConnectDemo(devices: sample(5, .extending).map { var d = $0; (d.state, d.link) = (.extending, .cable); return d }),
            "connect-waves": ConnectDemo(devices: sample(5, .extending).map { var d = $0; (d.state, d.link) = (.extending, .wifi); return d }),
            "connect-noapp": ConnectDemo(devices: sample(1, .failed, lead: "android", link: .usb, trouble: .appNotOpened)),
            "connect-long-names": ConnectDemo(devices: sample(3, .denied).map {
                var d = $0; d.name = "Alexandra's \(d.name) in the studio"; return d
            }),
            "connect-asking": ConnectDemo(devices: sample(2, .extending), wanted: .receiver),
            "connect-asking-many": ConnectDemo(devices: sample(5, .extending), wanted: .receiver),
            "connect-below": ConnectDemo(devices: below(.extending)),
            "connect-below-open": ConnectDemo(devices: below(.extending), picked: .device("mac")),
            "connect-below-mac": ConnectDemo(devices: below(.extending), picked: .me),
            "connect-below-beside": ConnectDemo(devices: below(.extending), picked: .device("ipad")),
            "connect-below-failed": ConnectDemo(devices: below(.failed)),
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
        for (name, trouble) in [("reopen", TroubleKind.reopen), ("not-recognised", .notRecognised)] {
            for count in [1, 3] { all["connect-\(count)-\(name)"] = ConnectDemo(devices: sample(count, .denied, trouble: trouble)) }
        }
        for (name, kind) in [("ipad", DeviceKind.ipad), ("iphone", .iphone), ("android", .android), ("pc", .pc)] {
            all["others-\(name)"] = ConnectDemo(devices: sample(3), others: kind)
            all["others-\(name)-open"] = ConnectDemo(devices: sample(3), others: kind, showsControls: true)
        }
        return all.mapValues { demo in { AnyView(demo) } }
    }
}
#endif
