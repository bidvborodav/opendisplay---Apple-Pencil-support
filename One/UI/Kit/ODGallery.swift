#if DEBUG
import SwiftUI

/// Every control and state, to compare with the manual.
struct ODGallery: View {
    @State private var page = 1
    @State private var mode = "extend"
    @State private var on = true
    @State private var off = false
    @State private var active: Int? = 1
    @State private var pressed = "none"
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODSheet(page: $page, pages: ["connect", "picture", "permissions", "app"]) {
            ODKey("plate") {}
        } notice: {
            ODNotice(text: "this shuts down Spare Mac now. an app with unsaved changes can still stop it.",
                     onCancel: { pressed = "cancelled" }) {
                ODKey("cancel") { pressed = "cancel" }
                ODKey("shut down", kind: .fault) { pressed = "shut down" }
            }
        } content: {
            ODHead(number: "1", title: "connect") { ODStateMark(TransmitterState.ready).padding(.bottom, 5) }
            Text("Spare Mac is listening. press connect.").od(.body).foregroundStyle(palette.ink).padding(.bottom, 12)
            ODRow(number: 1, label: "Spare Mac", note: "on the cable", active: active == 1, onActive: { active = 1 }) {
                ODKey("connect", kind: .press) { pressed = "connect" }
            }
            ODRow(number: 2, label: "mode", note: "each screen adds space.", active: active == 2, onActive: { active = 2 }) {
                ODKeyGroup(label: "mode", options: [("extend", "extend"), ("mirror", "mirror")], selection: $mode)
            }
            ODRow(number: 3, label: "quality", note: "sends the most detail the receiver can show. start here.",
                  active: active == 3, stacked: true, onActive: { active = 3 }) {
                ODKeyGroup(label: "quality", options: [("a", "best"), ("b", "balanced"), ("c", "fast")],
                           selection: .constant("a"))
            }
            ODRow(label: "shared mouse and keyboard", inset: true) {
                Toggle("shared mouse and keyboard", isOn: $on).toggleStyle(ODSwitchStyle())
            }
            ODRow(label: "performance overlay", inset: true) {
                Toggle("performance overlay", isOn: $off).toggleStyle(ODSwitchStyle())
            }
            ODRow(label: "arrangement", inset: true) { ODKey("arrange displays…") {}.disabled(true) }
            Text("pressed: \(pressed), row \(active ?? 0)").od(.note).foregroundStyle(palette.muted)
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(TransmitterState.allCases, id: \.self) { ODStateMark($0) }
                }
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(ReceiverState.allCases, id: \.self) { ODStateMark($0) }
                    HStack(spacing: 8) {
                        ODCallout(number: 1, label: "mode") { active = 2 }
                        ODCallout(number: 2, active: true, label: "quality") { active = 3 }
                    }
                }
            }
            .padding(.top, 12)
        }
    }
}
#endif
