import SwiftUI

/// Receiver page 2: can I use this mac too?
struct SharePage: View {
    let state: ReceiverState
    let sender: String
    /// While no mac is connected, the switch can be set for the next one.
    var link = DeviceLink.cable
    @Binding var isOn: Bool
    let permission: PermissionAnswer
    /// Still missing after the person came back from macOS.
    var tried = false
    var os = ProcessInfo.processInfo.operatingSystemVersion
    /// The name in the lists of System Settings.
    let appName: String
    /// Turning it off in use needs an answer first: this mac may have no mouse of its own.
    @State var asking = false
    @State var active: Int?
    let act: (PermissionKey) -> Void
    /// The switch asked, so it gets the focus back.
    @FocusState private var onSwitch: Bool
    @Environment(\.odPalette) private var palette

    var body: some View {
        let cable = link != .wifi, on = isOn && cable, live = state.hasPicture
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: "2", title: "share input") { ODStateMark(state).padding(.bottom, 5) }
            ODFigure(state, sender: sender, link: link, windowed: true,
                     callouts: live ? [.init(number: 1, place: .edge, label: "push here")] : [], active: active) { active = $0 }
            ReceiverSentence(text: state == .shared ? state.say(sender) : on && permission == .allowed
                ? "push the pointer against an edge of the picture for a moment. it crosses to this mac."
                : "use the other mac's mouse and keyboard on this mac too.")
            ODRow(number: live ? 1 : nil, label: "shared mouse and keyboard",
                  note: cable ? "works over a direct cable." : "connect a cable first. it stays off on wifi.",
                  active: active == 1, onActive: { active = 1 }) {
                Toggle("shared mouse and keyboard", isOn: Binding { on } set: {
                    if !$0, state == .shared { asking = true } else { isOn = $0 }
                })
                .toggleStyle(ODSwitchStyle())
                .focused($onSwitch)
                .disabled(!cable)
            }
            if on, asking {
                ODNotice(text: "you are using the other mac's mouse and keyboard. they stop here when you turn this off. "
                            + "you need this mac's own mouse or keyboard to turn it on again.",
                         onCancel: { asking = false }) {
                    ODKey("keep it on") { asking = false }
                    ODKey("turn off", kind: .fault) { (asking, isOn) = (false, false) }
                }
            } else if on {
                PermissionRow(inset: live, isNext: permission != .allowed,
                              words: PermissionWords(.accessibility, permission, why: "lets the other mac's mouse and keyboard work here.",
                                                     tried: tried, os: os, appName: appName), act: act)
                if permission == .allowed {
                    ODRow(label: "take them back", note: "press on the other mac.", inset: live) {
                        Text("⌃⌥⌘ esc").od(.label).foregroundStyle(palette.ink)
                            .padding(.horizontal, ODSpace.s2 + ODStroke.hair).padding(.vertical, ODSpace.s1)
                            .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.edge, lineWidth: ODStroke.hair) }
                            .accessibilityLabel("control option command escape")
                    }
                }
            } else {
                ODRightWrong(right: (.direct, "one cable, mac to mac"), wrong: (.router, "a router in between"))
            }
        }
        .onChange(of: asking) { if !asking { onSwitch = true } }
        // The pointer went home, so there is nothing left to ask.
        .onChange(of: state) { if state != .shared { asking = false } }
    }
}
