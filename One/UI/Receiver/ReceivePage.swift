import SwiftUI

/// Receiver page 1: the two macs, one sentence when the person has something to do, and the options of the mac that was pressed.
struct ReceivePage: View {
    enum Part { case me, other }
    enum Action { case showWindow, fullScreen, checkForUpdates, permission(PermissionKey) }

    private static let top: CGFloat = 164, lifted: CGFloat = 62

    let state: ReceiverState
    /// The mac that sends.
    let sender: String
    var link = DeviceLink.cable
    /// How the other mac lists this one. Empty means the name of this computer.
    @Binding var name: String
    let computerName: String
    /// Such as "3024 × 1900 at 60 fps".
    let picture: String
    /// The other mac is the one to update.
    var otherIsOld = false
    var canCheckForUpdates = true
    /// The other mac's mouse and keyboard may work here.
    @Binding var shares: Bool
    let permission: PermissionAnswer
    /// Still missing after the person came back from macOS.
    var tried = false
    var os = ProcessInfo.processInfo.operatingSystemVersion
    /// The name in the lists of System Settings.
    let appName: String
    /// The mac whose options are open. The sheet keeps it.
    @Binding var picked: Part?
    /// A question above the page wants Escape for itself.
    var hasEscape = true
    /// Turning control off needs an answer first.
    @State var asking = false
    let act: (Action) -> Void
    @State private var gate = PressGate()
    /// The number that is lit on the drawing and in its row.
    @State private var active: Int?

    var body: some View {
        let pick = picked == .other && !state.hasPicture || picked == .me && state == .hidden ? nil : picked
        let listed = name.isEmpty ? computerName : name, line = state.strip(listed.short(), otherIsOld: otherIsOld)
        let needsUpdate = state == .update && !otherIsOld
        ODTabHead("receive")
        ODDeck(top: pick == nil ? Self.top : Self.lifted, hasStrip: line != nil, isOpen: pick != nil, pressBeside: { once(hide) }) {} strip: {
            if let line { ODStrip(line: line, onPress: needsUpdate ? { once { picked = .me } } : nil) {} }
        } options: {
            switch pick {
            case .me:
                ReceiverOptions(hasPicture: state.hasPicture, picture: picture, name: $name, computerName: computerName, needsUpdate: needsUpdate,
                                canCheckForUpdates: canCheckForUpdates, hasEscape: hasEscape, active: $active, hide: hide, act: act)
            case .other:
                ControlOptions(state: state, sender: sender, link: link, isOn: $shares, permission: permission, tried: tried, os: os, appName: appName,
                               hasEscape: hasEscape, asking: $asking, active: $active, hide: hide) { act(.permission($0)) }
            case nil: EmptyView()
            }
        } drawing: {
            ReceiverMap(state: state, sender: sender, link: link, otherIsOld: otherIsOld, picked: pick, active: active) { part in
                once {
                    if part == .me, state == .hidden { act(.showWindow) } else { picked = picked == part ? nil : part }
                }
            }
        }
        // It must not open again by itself with the next picture.
        .onChange(of: pick) {
            (active, asking) = (nil, false)
            if pick == nil { picked = nil }
        }
    }

    private func once(_ job: () -> Void) { if gate.accepts() { job() } }
    private func hide() { picked = nil }
}

/// The mac that sends on the left, this mac on the right. Both can be pressed.
private struct ReceiverMap: View {
    private static let names: CGFloat = 154
    let state: ReceiverState, sender: String, link: DeviceLink, otherIsOld: Bool
    let picked: ReceivePage.Part?
    let active: Int?
    let press: (ReceivePage.Part) -> Void
    @State private var over: ReceivePage.Part?

    var body: some View {
        let live = state.hasPicture, cable = link != .wifi, theirs = state == .update && otherIsOld
        ZStack(alignment: .topLeading) {
            ForEach([ReceivePage.Part.other, .me], id: \.self) { MapFrame(frame: Self.frame($0), look: look($0)) }
            ODFigure(look: ODFigureLook(state, windowed: picked == .other && cable, otherIsOld: otherIsOld), link: link, isHinted: state == .hidden,
                     callouts: callouts(live, cable), active: active)
                .allowsHitTesting(false)
            spot(.other, live ? sender.short() : "other mac", spoken: live ? "\(sender). show its options" : "the other mac", opens: live, hasState: theirs)
                .disabled(!live)
            spot(.me, "this mac", spoken: state == .hidden ? "this mac, window closed. show the window" : "this mac, \(state.word). show its options",
                 opens: state != .hidden, hasState: !theirs)
        }
        .frame(width: ODSize.pageWidth, height: ODSize.receiverMap)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("macs")
        // Outside the group, which they would stretch.
        .background { MapRings(centre: CGPoint(x: 320, y: 88), isFaint: live) }
    }

    private static func frame(_ part: ReceivePage.Part) -> CGRect {
        CGRect(centre: CGPoint(x: part == .me ? 320 : 88, y: 116), width: 168, height: 158)
    }

    private func look(_ part: ReceivePage.Part) -> MapFrame.Look { picked == part ? .on : over == part ? .over : .off }

    /// They need a picture to point at, and the rows ask for the same.
    private func callouts(_ live: Bool, _ cable: Bool) -> [ODFigure.Callout] {
        switch picked {
        case .me where live: [.init(number: 1, place: .picture), .init(number: 2, place: .name)]
        case .other where cable: [.init(number: 1, place: .edge)]
        default: []
        }
    }

    private func spot(_ part: ReceivePage.Part, _ name: String, spoken: String, opens: Bool, hasState: Bool) -> some View {
        let frame = Self.frame(part)
        return MapSpot(frame: frame, top: Self.names - frame.minY, look: look(part),
                       onHover: { if $0 { over = part } else if over == part { over = nil } }, action: { press(part) }) {} words: {
            MapName(name: name, opens: opens, look: look(part))
            if hasState { ODStateMark(state, small: true) }
        }
        .accessibilityLabel(spoken)
        .position(x: frame.midX, y: frame.midY)
    }
}
