import SwiftUI

/// The four pages of the mac that sends.
struct TransmitterSheet: View {
    var inMenuBar = false
    @ObservedObject private var model = TransmitterModel.shared
    @ObservedObject private var controller = SenderController.shared
    @ObservedObject private var permissions = PermissionModel.shared
    @ObservedObject private var app = PresentationStore.shared
    @State private var page = 1
    @State private var selected: DeviceItem.ID?
    @State private var dismissed: DeviceItem.ID?
    /// Page 1.1 is open, about this device.
    @State private var others: DeviceKind?
    /// The mode in the question.
    @State private var wanted: AppMode?

    var body: some View {
        ODSheet(title: inMenuBar ? ConnectHelp.count(model.devices) ?? "OpenDisplay" : "OpenDisplay", inMenuBar: inMenuBar,
                page: Binding { page } set: { (page, others) = ($0, nil) },
                pages: ["connect", "picture", "permissions", "app"]) {
            ModePlate(mode: .transmitter, asking: wanted != nil) {
                if AppMode.transmitter.asksBeforeSwitching(to: $0, busy: held > 0) { wanted = $0 } else { ModeSwitch.go($0) }
            }
        } notice: {
            if let wanted { ModeNotice(wanted: wanted) { self.wanted = nil } go: { ModeSwitch.go(wanted) } }
        } content: {
            switch page {
            case 1:
                if let others { OtherDevicesPage(kind: others) { self.others = nil } } else { connectPage }
            case 2:
                PicturePage(mode: Binding { controller.mode } set: { setMode($0) }, quality: Binding { controller.quality } set: { setQuality($0) },
                            live: held) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
            case 3:
                PermissionsPage(answers: [
                    .screenRecording: permissions.screenRecording, .accessibility: permissions.accessibility,
                    .localNetwork: .init(foundReceiver: !controller.discovered.isEmpty, networkDenied: controller.localNetworkDenied),
                ], tried: permissions.tried, appName: permissions.appName, act: permissions.act)
            default:
                AppPage(presentation: $app.presentation, macs: model.devices.filter { model.canShutDown.contains($0.id) },
                        live: model.devices.filter(\.state.isLive).count, canCheckForUpdates: false, act: act)
            }
        }
    }

    /// Every one of them restarts after a change on page 2.
    private var held: Int { model.devices.filter(\.state.holdsASession).count }

    private var connectPage: some View {
        ConnectPage(devices: model.devices, extends: controller.mode == .extend, inMenuBar: inMenuBar,
                    // Escape belongs to the question while there is one, and an open card would take it.
                    selected: Binding { wanted == nil ? selected : nil } set: {
                        selected = $0
                        // What each size gives can change without word from the device.
                        if let id = $0 { model.session(for: id)?.refreshDisplaySize() }
                    },
                    dismissed: $dismissed) { model.connect($0.id) } disconnect: { model.disconnect($0.id) } setSize: {
            model.session(for: $0.id)?.setDisplaySize($1)
        } openPermissions: { page = 3 } openOtherDevices: { others = $0 ?? .ipad }
    }

    private func setMode(_ mode: CaptureMode) {
        guard mode != controller.mode else { return }
        UserDefaults.standard.set(mode.rawValue, forKey: "mode")
        controller.mode = mode
        controller.restartAll()
    }

    private func setQuality(_ quality: StreamQuality) {
        guard quality != controller.quality else { return }
        controller.quality = quality
        controller.restartAll()
    }

    private func act(_ action: AppPage.Action) {
        switch action {
        case .shutDown(let id):
            model.session(for: id)?.sender.requestPower(.shutdown)
            page = 1
        case .disconnectAll:
            controller.disconnectAll()
            page = 1
        case .showLogs: Log.revealInFinder()
        case .checkForUpdates: break // no updates before the release
        case .quit: NSApp.terminate(nil)
        }
    }
}
