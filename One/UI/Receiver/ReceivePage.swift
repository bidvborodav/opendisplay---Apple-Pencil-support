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

    var body: some View {
        let live = state.hasPicture
        VStack(alignment: .leading, spacing: 0) {
            ODTabHead("receive")
            ReceiverStage(state: state, sentence: state.say(sender, otherIsOld: otherIsOld)) {
                // Numbers and rows are there in every state, so no control moves.
                ODFigure(state, sender: sender, link: link, otherIsOld: otherIsOld,
                         callouts: [.init(number: 1, place: .picture, label: "picture"), .init(number: 2, place: .name, label: "name")],
                         active: active) { active = $0 }
            }
            ODRow(number: 1, label: "picture", note: live ? picture : "no picture yet.", active: active == 1, onActive: { active = 1 }) {
                if state == .hidden {
                    ODKey("show window", kind: .press) { act(.showWindow) }
                } else {
                    ODKey("full screen") { act(.fullScreen) }.disabled(!live)
                }
            }
            ODRow(number: 2, label: "name", note: "how the other mac lists this one.", active: active == 2, onActive: { active = 2 }) {
                ODField(label: "name", prompt: computerName, text: $name)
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

/// The panel of a receiver page: the state above the drawing, what to do below it.
struct ReceiverStage<Drawing: View>: View {
    let state: ReceiverState
    /// Nil when the drawing says it.
    let sentence: String?
    @ViewBuilder let drawing: Drawing
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODStage {
            ODStateMark(state).accessibilitySortPriority(1) // VoiceOver reads it before the drawing
        } foot: {
            if let sentence { Text(sentence).od(.body).foregroundStyle(palette.ink) }
        } drawing: { drawing }
            .accessibilityElement(children: .contain)
            .padding(.bottom, ODSpace.s3)
    }
}
