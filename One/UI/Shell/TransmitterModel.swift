import AppKit
import Combine
import CoreGraphics

/// The engine's devices as the pages draw them. One for the window and the menu bar.
/// Creating it starts the search, so receiver mode must never touch it.
@MainActor
final class TransmitterModel: ObservableObject {
    static let shared = TransmitterModel()

    @Published private(set) var devices: [DeviceItem] = []
    /// The devices that offer to be shut down now.
    @Published private(set) var canShutDown: Set<DeviceItem.ID> = []

    /// The page of the sheet. The first touch can open page 2.
    @Published private(set) var page = TransmitterPage.connect
    /// "other devices" is open in front of page 1, about this device.
    @Published var others: DeviceKind?

    func turn(to page: TransmitterPage) { (self.page, others) = (page, nil) }

    private let controller = SenderController.shared
    private var entries: [DeviceItem.ID: SenderController.DeviceEntry] = [:]
    private var ids = DeviceIDs()
    /// What each device said it is, for as long as the app runs.
    private var kinds: [DeviceItem.ID: String] = [:]
    private var watches: Set<AnyCancellable> = []
    private var sessionWatches: [AnyCancellable] = []
    private var isWaiting = false
    private var names: [DeviceItem.ID: [String]] = [:]
    /// After each step, with what the list alone does not say.
    var onChange: ((TransmitterChange) -> Void)?
    private var change = TransmitterChange(devices: [])

    /// The device that was pressed while screen recording was missing.
    private var blocked: DeviceItem.ID?
    private var isPressing = false
    private var permissionWatch: AnyCancellable?
    private static let pressedKey = "pressedDevice"
    /// Connects when it is in sight again, after the app had to reopen.
    private var pressed = PressedDevice(names: [])
    /// The app came back for a device, so its window has to show.
    let resumes: Bool

    init() {
        let mayRecord = CGPreflightScreenCaptureAccess()
        if mayRecord { pressed = PressedDevice(names: Set(UserDefaults.standard.stringArray(forKey: Self.pressedKey) ?? [])) }
        UserDefaults.standard.removeObject(forKey: Self.pressedKey)
        resumes = !pressed.names.isEmpty
        controller.mayStartByItself = { PermissionModel.shared.screenRecording == .allowed }
        controller.onCaptureRefused = { [weak self] session in
            guard await PermissionModel.shared.readScreenRecording() != .allowed else { return false }
            if let self, let id = entries.first(where: { self.controller.session(for: $0.value) === session })?.key { block(id) }
            return true
        }
        controller.onEnded = { [weak self] session, end in
            guard let self, let id = names.first(where: { $0.value.contains(session.id) })?.key else { return }
            change.ended.append((id, end))
        }
        controller.onInputBlocked = { [weak self] in
            guard PermissionModel.shared.askForAccessibility() else { return }
            self?.turn(to: .permissions)
            MainWindow.show()
        }
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in self?.controller.searchAgainIfDenied() }.store(in: &watches)
        controller.objectWillChange.sink { [weak self] in self?.changed() }.store(in: &watches)
        // The list of sessions says only who is there. Each one says how it is.
        controller.$sessions.sink { [weak self] sessions in
            self?.sessionWatches = sessions.map { $0.objectWillChange.sink { self?.changed() } }
        }.store(in: &watches)
        // A display may have moved to another side.
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in self?.changed() }.store(in: &watches)
        rebuild()
    }

    /// Looked up at each press: an entry or a session may have changed since the page was drawn.
    func session(for id: DeviceItem.ID) -> DeviceSession? {
        entries[id].flatMap(controller.session(for:)).flatMap { session in
            controller.sessions.contains { $0 === session } ? session : nil
        }
    }

    /// Connects, or does what screen recording needs first. `showOptions` opens those of this mac, when a person has to read there.
    func connect(_ id: DeviceItem.ID, showOptions: @escaping () -> Void) {
        guard !isPressing else { return }
        isPressing = true
        Task {
            defer { isPressing = false }
            let permissions = PermissionModel.shared, step = await permissions.pressStep()
            guard step != .connect else {
                blocked = nil
                change.pressed.insert(id)
                return start(id)
            }
            // The first press says that it takes a reopening, the next one does it.
            let isKnown = blocked == id
            block(id)
            UserDefaults.standard.set(names[id], forKey: Self.pressedKey)
            switch step {
            case .reopen: if isKnown { permissions.act(.screenRecording, .reopen) }
            case .reset: showOptions()
            default:
                permissions.act(.screenRecording, .openSettings)
                // A double click must not open System Settings over the alert.
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// Shows under this mac what screen recording needs.
    private func block(_ id: DeviceItem.ID) {
        blocked = id
        permissionWatch = PermissionModel.shared.objectWillChange.sink { [weak self] in self?.changed() }
        changed()
    }

    /// Also tries a failed device again.
    private func start(_ id: DeviceItem.ID) {
        if let session = session(for: id) {
            controller.retry(session)
        } else if let target = entries[id]?.preferredTarget {
            controller.connect(to: target, userInitiated: true)
        }
    }

    func disconnect(_ id: DeviceItem.ID) {
        if let session = session(for: id) { controller.disconnect(session) }
    }

    /// The change is not in the values yet. Many changes in one go, such as a restart of
    /// every session, become one.
    private func changed() {
        guard !isWaiting else { return }
        isWaiting = true
        DispatchQueue.main.async { [weak self] in
            self?.isWaiting = false
            self?.rebuild()
        }
    }

    private func rebuild() {
        var found: [DeviceItem] = [], offers: Set<DeviceItem.ID> = []
        var resumed: DeviceItem.ID?
        entries = [:]
        for entry in controller.deviceEntries {
            let session = controller.session(for: entry), installID = controller.installID(for: entry)
            let names = [session?.id, entry.preferredTarget?.sessionID, entry.id, installID].compactMap { $0 }
            let known = ids.id(for: names)
            // Two entries for one device, until the engine sees it too.
            let id = entries[known] == nil ? known : entry.id
            entries[id] = entry
            if let word = session?.deviceKind { kinds[id] = word }
            if session?.powerActions.contains(.shutdown) == true { offers.insert(id) }
            let wifi = entry.wifiTarget.map { [$0.sessionID] } ?? []
            self.names[id] = names + wifi
            if pressed.takes(names + wifi, hasSession: session != nil) { resumed = id }
            found.append(item(id, entry, session, installID: installID))
        }
        found.sort { ids.isOlder($0.id, than: $1.id) }
        if devices != found { devices = found }
        if canShutDown != offers { canShutDown = offers }
        change.devices = found
        onChange?(change)
        change = TransmitterChange(devices: found)
        if let resumed { start(resumed) }
    }

    private func item(_ id: DeviceItem.ID, _ entry: SenderController.DeviceEntry, _ session: DeviceSession?,
                      installID: String?) -> DeviceItem {
        var udid: String?
        if case .usb(let cabled) = entry.usbTarget { udid = cabled }
        var item = DeviceItem(id: id, name: entry.name,
                              kind: DeviceKind(hello: kinds[id], udid: udid, name: entry.name),
                              link: link(entry, session),
                              state: TransmitterState(session?.phase, inputAway: session?.inputAway ?? false),
                              trouble: TroubleKind(session?.phase),
                              side: installID.flatMap(DisplayArrangement.savedSide))
        if session == nil, id == blocked {
            switch PermissionModel.shared.pressAnswer {
            case .connect: break
            case .reopen: (item.state, item.trouble) = (.denied, .reopen)
            case .reset: (item.state, item.trouble) = (.denied, .notRecognised)
            case .ask, .openSettings: item.state = .denied
            }
        }
        if let session {
            item.size = session.displaySize
            item.looksLike = session.displaySizeOutcomes.first { $0.choice == session.displaySize }
                .map { "\($0.desktop.pointsWide) × \($0.desktop.pointsHigh)" }
        }
        return item
    }

    private func link(_ entry: SenderController.DeviceEntry, _ session: DeviceSession?) -> DeviceLink {
        if let session { return session.onUSB ? .usb : session.wired ? .cable : .wifi }
        if entry.usbTarget != nil { return .usb }
        guard case .wifi(let result) = entry.wifiTarget else { return .wifi }
        return result.interfaces.contains(where: DirectCable.isDirectLink) ? .cable : .wifi
    }
}
