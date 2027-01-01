import SwiftUI

/// Page 1: the drawing, one sentence when the person has something to do, and the options of what was pressed.
struct ConnectPage: View {
    enum Action {
        /// Connects, and helps with a missing permission.
        case connect(DeviceItem)
        case disconnect(DeviceItem), resize(DeviceItem, DisplaySize)
        /// With the kind of the device that has no app yet.
        case openOtherDevices(DeviceKind?)
        case arrange, permission(PermissionKey)
    }

    private static let top: CGFloat = 118, lifted: CGFloat = 16
    /// With a row below this mac there is less room above. What stands low, with high options, goes up further: it stays in sight.
    private static let topOfTall: CGFloat = 74, liftedFar: CGFloat = -64

    let devices: [DeviceItem]
    @Binding var mode: CaptureMode
    @Binding var quality: StreamQuality
    /// Screen recording, in the options of this mac. Nil while it is allowed.
    var recording: PermissionWords?
    /// The part whose options are open. The sheet keeps it.
    @Binding var picked: MapPick?
    /// A question above the page wants Escape for itself.
    var hasEscape = true
    @State var showsControls = false
    let act: (Action) -> Void
    @State private var turned = 0
    @State private var gate = PressGate()
    /// The number that is lit on the drawing and in its row.
    @State private var active: Int?

    var body: some View {
        let near = ConnectMap.order(devices.filter { $0.state != .idle })
        let page = ConnectMap.clamped(turned, count: near.count), shown = ConnectMap.shown(near, page: page)
        let open = near.first { .device($0.id) == picked && !$0.state.connectsOnPress }
        let pick: MapPick? = picked == .me ? .me : open.map { .device($0.id) }
        let numbers = MapDrawing.numbers(pick, shown: shown, near: near, extends: mode == .extend)
        let line = ConnectStrip.line(for: near), talk = ConnectStrip.device(in: near)
        ODTabHead("connect", spoken: ConnectStrip.count(near))
        ODDeck(top: top(pick, shown, near), hasStrip: line != nil, isOpen: pick != nil, pressBeside: { once(hide) }) {
            ODKey("other devices") { hide(); act(.openOtherDevices(talk?.trouble == .appNotOpened ? talk?.kind : nil)) }
            Spacer()
            if near.count > ConnectMap.fit {
                let left = near.count - (page + 1) * ConnectMap.fit
                ODKey(left > 0 ? "\(left) more" : "back") { turned = left > 0 ? page + 1 : 0 }
                    .accessibilityLabel(left > 0 ? "show \(left) more devices" : "back to the first devices")
            }
        } strip: {
            if let line {
                let reopens = talk?.trouble == .reopen
                ODStrip(line: line, onPress: talk == nil || reopens ? nil : { once { speak(about: talk, near) } }) {
                    if reopens, let talk { ODKey("reopen", kind: .press) { act(.connect(talk)) } }
                }
            }
        } options: {
            if let open {
                DeviceOptions(device: open, extends: mode == .extend, number: numbers[.size]?.number, hasEscape: hasEscape,
                              showsControls: $showsControls, active: $active, hide: hide, act: act)
            } else if pick == .me {
                MacOptions(mode: $mode, quality: $quality, recording: recording, canArrange: near.contains { $0.state.isLive || $0.state == .starting },
                           numbers: numbers, hasEscape: hasEscape, active: $active, hide: hide, act: act)
            }
        } drawing: {
            DeviceMap(shown: shown, near: near, picked: pick, hint: ConnectMap.hint(shown, of: near), numbers: numbers.values.sorted { $0.number < $1.number },
                      active: active, press: { device in once { press(device) } }, pressMe: { once { toggle(.me) } })
        }
        // It must not open again by itself when the device needs the person later.
        .onChange(of: pick) { old, new in
            active = nil
            if new == nil { picked = nil }
            if old != new { showsControls = false }
        }
        // A device that connects moves to the first page of the map, so the map turns back to it.
        .onChange(of: near.filter { $0.state != .ready }.count) { old, new in if new > old { turned = 0 } }
    }

    private func top(_ pick: MapPick?, _ shown: [DeviceItem], _ near: [DeviceItem]) -> CGFloat {
        let below = near.count > 1 ? MapPlace.places(for: shown).first { $0.value == .below }?.key : nil
        if let below, pick == .device(below) { return Self.liftedFar }
        if pick == .me, recording != nil, near.count > 1 { return Self.liftedFar }
        return pick != nil ? Self.lifted : below != nil ? Self.topOfTall : Self.top
    }

    private func once(_ job: () -> Void) { if gate.accepts() { job() } }
    private func hide() { picked = nil }
    private func toggle(_ part: MapPick) { picked = picked == part ? nil : part }

    private func press(_ device: DeviceItem) {
        guard device.state.connectsOnPress else { return toggle(.device(device.id)) }
        hide()
        act(.connect(device))
    }

    /// The device may stand on another page of the map. A missing permission belongs to this mac.
    private func speak(about device: DeviceItem?, _ near: [DeviceItem]) {
        guard let device else { return }
        guard device.state != .denied else { return picked = .me }
        turned = ConnectMap.page(of: device.id, in: near)
        picked = .device(device.id)
    }
}
