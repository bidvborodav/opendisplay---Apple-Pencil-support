import SwiftUI

/// Receiver page 1: is a picture arriving?
struct ReceivePage: View {
    enum Action { case showWindow, fullScreen, checkForUpdates }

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
    /// The number that is lit in the figure and in its row.
    @State var active: Int?
    let act: (Action) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        let live = state.hasPicture
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: "1", title: "receive") { ODStateMark(state).padding(.bottom, 5) }
            ODFigure(state, sender: sender, link: link,
                     callouts: [.init(number: 1, place: .name, label: "name")]
                         + (live ? [.init(number: 2, place: .picture, label: "picture")] : []),
                     active: active) { active = $0 }
            ReceiverSentence(text: state == .update && otherIsOld
                ? "the two macs run versions that do not match. update OpenDisplay on the other mac." : state.say(sender))
            ODRow(number: 1, label: "name", note: "how the other mac lists this one.", active: active == 1,
                  onActive: { active = 1 }) {
                ODField(label: "name", prompt: computerName, text: $name)
            }
            if live {
                ODRow(number: 2, label: "picture", note: picture, active: active == 2, onActive: { active = 2 }) {
                    if state == .hidden {
                        ODKey("show window", kind: .press) { act(.showWindow) }
                    } else {
                        ODKey("full screen") { act(.fullScreen) }
                    }
                }
            }
            if state == .update {
                ODRow(label: "version", note: "update \(otherIsOld ? "the other" : "this") mac, then connect again.", inset: true) {
                    if !otherIsOld { ODKey("check for updates…", kind: .press) { act(.checkForUpdates) } }
                }
            }
        }
    }
}

extension ReceiverState {
    /// A picture arrives, in sight or not.
    var hasPicture: Bool { [.receiving, .hidden, .shared].contains(self) }
}

/// The sentence under the figure of a receiver page.
struct ReceiverSentence: View {
    let text: String
    @Environment(\.odPalette) private var palette

    var body: some View {
        Text(text).od(.body).foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            .padding(.vertical, 12)
            .onChange(of: text) { _, text in AccessibilityNotification.Announcement(text).post() }
    }
}
