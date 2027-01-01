import SwiftUI

/// The three pages of the mac that sends.
struct TransmitterSheet: View {
    var inMenuBar = false
    @ObservedObject private var model = TransmitterModel.shared
    @ObservedObject private var controller = SenderController.shared
    @ObservedObject private var permissions = PermissionModel.shared
    @ObservedObject private var app = PresentationStore.shared
    @AppStorage(Sounds.key) private var sounds = true
    /// The part of the drawing whose options are open.
    @State private var picked: MapPick?
    /// The mode in the question.
    @State private var wanted: AppMode?

    var body: some View {
        ODSheet(inMenuBar: inMenuBar, isDrawing: model.page == .connect && model.others == nil,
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
        // Another page folds the options away.
        .onChange(of: model.page) { picked = nil }
    }

    private var held: Int { model.devices.filter(\.state.holdsASession).count }

    private var connectPage: some View {
        ConnectPage(devices: model.devices, mode: Binding { controller.mode } set: { setMode($0) },
                    quality: Binding { controller.quality } set: { setQuality($0) }, recording: recording,
                    picked: Binding { picked } set: {
                        picked = $0
                        // What each size gives can change without word from the device.
                        if case .device(let id) = $0 { model.session(for: id)?.refreshDisplaySize() }
                    }, hasEscape: wanted == nil, act: act)
    }

    /// Nil when it is allowed, or before macOS has answered.
    private var recording: PermissionWords? {
        let answer = permissions.screenRecording
        guard ![.allowed, .unknown].contains(answer) else { return nil }
        return PermissionWords(.screenRecording, answer, tried: permissions.tried.contains(.screenRecording),
                               os: ProcessInfo.processInfo.operatingSystemVersion, appName: permissions.appName)
    }

    private func act(_ action: ConnectPage.Action) {
        switch action {
        case .connect(let device): model.connect(device.id) { picked = .me }
        case .disconnect(let device): model.disconnect(device.id)
        case .resize(let device, let size): model.session(for: device.id)?.setDisplaySize(size)
        case .openOtherDevices(let kind): model.others = kind ?? .ipad
        case .arrange:
            if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") { NSWorkspace.shared.open(url) }
        case .permission(let key): permissions.act(.screenRecording, key)
        }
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
