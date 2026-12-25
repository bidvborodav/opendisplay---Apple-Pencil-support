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
    var canCheckForUpdates = true
    /// The number that is lit in the figure and in its row.
    @State var active: Int?
    let act: (Action) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        let live = state.hasPicture
        VStack(alignment: .leading, spacing: 0) {
            ODTabHead(title: "receive") { ODStateMark(state).padding(.bottom, ODSpace.s3) }
            ODFigure(state, sender: sender, link: link, otherIsOld: otherIsOld,
                     callouts: [.init(number: 1, place: .name, label: "name")]
                         + (live ? [.init(number: 2, place: .picture, label: "picture")] : []),
                     active: active) { active = $0 }
            let sentence = state.say(sender, otherIsOld: otherIsOld)
            if let sentence { ReceiverSentence(text: sentence) }
            ODRow(start: sentence == nil ? .figure : .line, number: 1, label: "name", note: "how the other mac lists this one.", active: active == 1,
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
            if state == .update, !otherIsOld {
                ODRow(label: "version", note: "update this mac, then connect again.", inset: true) {
                    ODKey("check for updates…", kind: .press) { act(.checkForUpdates) }.disabled(!canCheckForUpdates)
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
            .frame(maxWidth: .infinity, minHeight: ODSize.sentence, alignment: .topLeading)
            .padding(.vertical, ODSpace.s3)
    }
}
