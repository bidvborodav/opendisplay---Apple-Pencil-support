import SwiftUI

/// The four pages of the mac that sends.
struct TransmitterSheet: View {
    var inMenuBar = false
    @ObservedObject private var model = TransmitterModel.shared
    @ObservedObject private var controller = SenderController.shared
    @ObservedObject private var permissions = PermissionModel.shared
    @ObservedObject private var app = PresentationStore.shared
    @AppStorage(Sounds.key) private var sounds = true
    @State private var selected: DeviceItem.ID?
    @State private var dismissed: DeviceItem.ID?
    /// The mode in the question.
    @State private var wanted: AppMode?

    var body: some View {
        ODSheet(inMenuBar: inMenuBar,
                page: Binding { model.page.rawValue } set: { model.turn(to: TransmitterPage(rawValue: $0) ?? .connect) },
                pages: TransmitterPage.names) {
            ModePlate(mode: .transmitter, asking: wanted != nil) {
                if AppMode.transmitter.asksBeforeSwitching(to: $0, busy: held > 0) { wanted = $0 } else { ModeSwitch.go($0) }
            }
        } notice: {
            if let wanted { ModeNotice(wanted: wanted) { self.wanted = nil } go: { ModeSwitch.go(wanted) } }
        } content: {
            switch model.page {
            case .connect:
                if let others = model.others { OtherDevicesPage(kind: others, hasEscape: wanted == nil) { model.others = nil } } else { connectPage }
            case .picture:
                PicturePage(mode: Binding { controller.mode } set: { setMode($0) }, quality: Binding { controller.quality } set: { setQuality($0) },
                            live: held) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
            case .permissions:
                PermissionsPage(answers: [
                    .screenRecording: permissions.screenRecording, .accessibility: permissions.accessibility,
                    .localNetwork: .init(foundReceiver: !controller.discovered.isEmpty, networkDenied: controller.localNetworkDenied),
                ], tried: permissions.tried, appName: permissions.appName, act: permissions.act)
            case .app:
                AppPage(presentation: $app.presentation, sounds: $sounds,
                        macs: model.devices.filter { model.canShutDown.contains($0.id) },
                        live: model.devices.filter(\.state.isLive).count, canCheckForUpdates: false, act: act)
            }
        }
    }

    /// Every one of them restarts after a change on page 2.
    private var held: Int { model.devices.filter(\.state.holdsASession).count }

    private var connectPage: some View {
        ConnectPage(devices: model.devices, extends: controller.mode == .extend,
                    // Escape belongs to the question while there is one, and an open card would take it.
                    selected: Binding { wanted == nil ? selected : nil } set: {
                        selected = $0
                        // What each size gives can change without word from the device.
                        if let id = $0 { model.session(for: id)?.refreshDisplaySize() }
                    },
                    dismissed: $dismissed) { model.connect($0.id) { model.turn(to: .permissions) } } disconnect: { model.disconnect($0.id) } setSize: {
            model.session(for: $0.id)?.setDisplaySize($1)
        } openOtherDevices: { model.others = $0 ?? .ipad }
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
            model.turn(to: .connect)
        case .disconnectAll:
            controller.disconnectAll()
            model.turn(to: .connect)
        case .showLogs: Log.revealInFinder()
        case .checkForUpdates: break // no updates before the release
        case .quit: NSApp.terminate(nil)
        }
    }
}
