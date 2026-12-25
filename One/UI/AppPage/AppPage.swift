import SwiftUI

/// Where the app lives, and what ends things. Page 4 of the transmitter and page 3 of the receiver.
struct AppPage: View {
    enum Action: Equatable { case shutDown(DeviceItem.ID), disconnectAll, showLogs, checkForUpdates, quit }

    var number = "4"
    var quitNote = "ends every session."
    @Binding var presentation: AppPresentation
    /// The macs that offer to be shut down now.
    var macs: [DeviceItem] = []
    /// Live pictures.
    var live = 0
    var canCheckForUpdates = true
    /// The mac in the question. Nothing shuts down without it.
    @State var asking: DeviceItem.ID?
    let act: (Action) -> Void
    /// The key that asked gets the focus back.
    @FocusState private var key: DeviceItem.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: number, title: "app") {}
            ODRow(label: "show app in",
                  note: presentation == .background ? "open OpenDisplay again to see this sheet." : nil, stacked: true) {
                ODKeyGroup(label: "show app in", options: [(.menuBar, "menu bar"), (.dock, "dock"), (.background, "background")],
                           selection: $presentation)
            }
            if let mac = macs.first(where: { $0.id == asking }) {
                ODNotice(text: "this shuts down \(mac.name) now. an app with unsaved changes can still stop it.",
                         onCancel: { asking = nil }) {
                    ODKey("cancel") { asking = nil }
                    ODKey("shut down", kind: .fault) {
                        asking = nil
                        act(.shutDown(mac.id))
                    }
                    .accessibilityLabel("shut down \(mac.name)")
                }
                .padding(.bottom, ODSpace.s3)
            } else {
                ForEach(macs) { mac in
                    ODRow(label: "shut down \(mac.name)", note: "works over a direct cable.") {
                        ODKey("shut down") { asking = mac.id }.accessibilityLabel("shut down \(mac.name)")
                            .focused($key, equals: mac.id)
                    }
                }
            }
            if live > 1 {
                ODRow(label: "disconnect all", note: "ends \(live) pictures.") {
                    ODKey("disconnect all") { act(.disconnectAll) }
                }
            }
            ODRow(label: "logs", note: "stay on this mac until you share them.") {
                ODKey("show in Finder") { act(.showLogs) }.accessibilityLabel("show logs in Finder")
            }
            ODRow(label: "updates") {
                ODKey("check for updates…") { act(.checkForUpdates) }.disabled(!canCheckForUpdates)
            }
            ODRow(label: "quit", note: quitNote) {
                ODKey("quit") { act(.quit) }
            }
        }
        .onChange(of: asking) { old, new in if new == nil { key = old } }
        // A mac that left and came back must not find the question still open.
        .onChange(of: macs.map(\.id)) { if let asking, !macs.contains(where: { $0.id == asking }) { self.asking = nil } }
    }
}
