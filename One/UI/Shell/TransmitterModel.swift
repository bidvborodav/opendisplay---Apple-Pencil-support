import AppKit
import Combine

/// The engine's devices as the pages draw them. One for the window and the menu bar.
/// Creating it starts the search, so receiver mode must never touch it.
@MainActor
final class TransmitterModel: ObservableObject {
    static let shared = TransmitterModel()

    @Published private(set) var devices: [DeviceItem] = []
    /// The devices that offer to be shut down now.
    @Published private(set) var canShutDown: Set<DeviceItem.ID> = []

    private let controller = SenderController.shared
    private var entries: [DeviceItem.ID: SenderController.DeviceEntry] = [:]
    private var ids = DeviceIDs()
    /// What each device said it is, for as long as the app runs.
    private var kinds: [DeviceItem.ID: String] = [:]
    private var watches: Set<AnyCancellable> = []
    private var sessionWatches: [AnyCancellable] = []
    private var isWaiting = false

    init() {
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

    /// Connects, and tries a failed device again.
    func connect(_ id: DeviceItem.ID) {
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
            found.append(item(id, entry, session, installID: installID))
        }
        found.sort { ids.isOlder($0.id, than: $1.id) }
        if devices != found { devices = found }
        if canShutDown != offers { canShutDown = offers }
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
