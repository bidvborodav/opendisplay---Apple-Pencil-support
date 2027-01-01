import SwiftUI

/// The options of the mac that is a screen.
struct ReceiverOptions: View {
    let hasPicture: Bool
    let picture: String
    @Binding var name: String
    let computerName: String
    /// This mac is the one to update.
    let needsUpdate: Bool
    let canCheckForUpdates: Bool
    let hasEscape: Bool
    @Binding var active: Int?
    let hide: () -> Void
    let act: (ReceivePage.Action) -> Void

    var body: some View {
        ODOptions(title: "this mac", hasEscape: hasEscape, onHide: hide) {} content: {
            if needsUpdate {
                ODRow(label: "version", note: "the other mac has a newer version.") {
                    ODKey("check for updates…", kind: .press) { act(.checkForUpdates) }.disabled(!canCheckForUpdates)
                }
            }
            ODRow(number: hasPicture ? 1 : nil, label: "picture", note: hasPicture ? picture : nil, active: active == 1,
                  onActive: { active = 1 }) {
                ODKey("full screen") { act(.fullScreen) }.disabled(!hasPicture)
            }
            ODRow(number: hasPicture ? 2 : nil, label: "name", active: active == 2, onActive: { active = 2 }) {
                ODField(label: "name", prompt: computerName, text: $name)
            }
        }
    }
}

/// The options of the mac that sends: can its mouse and keyboard work here too?
struct ControlOptions: View {
    private static let control = "control this mac"
    let state: ReceiverState
    let sender: String
    let link: DeviceLink
    @Binding var isOn: Bool
    let permission: PermissionAnswer
    let tried: Bool
    let os: OperatingSystemVersion
    let appName: String
    let hasEscape: Bool
    /// Turning it off in use needs an answer first: this mac may have no mouse of its own.
    @Binding var asking: Bool
    @Binding var active: Int?
    let hide: () -> Void
    let act: (PermissionKey) -> Void
    /// The switch asked, so it gets the focus back.
    @FocusState private var onSwitch: Bool

    var body: some View {
        let cable = link != .wifi, on = isOn && cable
        ODOptions(title: sender, hasEscape: hasEscape && !asking, onHide: hide) {} content: {
            ODRow(number: cable ? 1 : nil, label: Self.control, note: note(cable, on), active: active == 1, onActive: { active = 1 }) {
                Toggle(Self.control, isOn: Binding { on } set: {
                    if !$0, state == .shared { asking = true } else { isOn = $0 }
                })
                .toggleStyle(ODSwitchStyle())
                .focused($onSwitch)
                .disabled(!cable)
                .opacity(cable ? 1 : 0.4)
            }
            if on, asking {
                ODNotice(title: "turn off control?", text: "\(sender)'s mouse and keyboard stop working here. to turn it on again, "
                            + "you need this mac's own mouse or keyboard.",
                         onCancel: { asking = false }) {
                    ODKey("keep it on") { asking = false }
                    ODKey("turn off", kind: .fault) { (asking, isOn) = (false, false) }
                }
                .padding(.bottom, ODSpace.s4)
            } else if on {
                if permission == .allowed {
                    ODTakeBack(note: "press on \(sender).", inset: true)
                } else {
                    PermissionRow(isNext: true, words: PermissionWords(.accessibility, permission, why: "lets \(sender)'s mouse and keyboard work here.",
                                                                       tried: tried, os: os, appName: appName), act: act)
                }
            }
            if !cable {
                ODRightWrong(right: (.direct, "one cable, mac to mac"), wrong: (.router, "a router in between")).padding(.bottom, ODSpace.s4)
            }
        }
        .onChange(of: asking) { if !asking { onSwitch = true } }
        // The pointer went home, so there is nothing left to ask.
        .onChange(of: state) { if state != .shared { asking = false } }
    }

    private func note(_ cable: Bool, _ on: Bool) -> String? {
        if !cable { return "connect a cable to use this." }
        if state == .shared { return "its mouse and keyboard are working here." }
        if !on { return "lets its mouse and keyboard work here." }
        return permission == .allowed ? "on \(sender), keep pushing the pointer against an edge of the picture. it crosses to this mac." : nil
    }
}
