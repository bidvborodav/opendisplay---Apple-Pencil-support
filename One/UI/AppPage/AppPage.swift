import SwiftUI

/// Where the app lives, and what ends things. Page 3 of the transmitter and page 2 of the receiver.
struct AppPage: View {
    enum Action: Equatable { case shutDown(DeviceItem.ID), disconnectAll, showLogs, checkForUpdates, quit }

    var quitNote = "disconnects every device."
    @Binding var presentation: AppPresentation
    @Binding var sounds: Bool
    /// The macs that offer to be shut down now.
    var macs: [DeviceItem] = []
    /// Live pictures.
    var live = 0
    var canCheckForUpdates = true
    var version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    /// The mac in the question. Nothing shuts down without it.
    @State var asking: DeviceItem.ID?
    let act: (Action) -> Void
    private static let row = ODSize.optionsRow
    /// The key that asked gets the focus back.
    @FocusState private var key: DeviceItem.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODTabHead("app")
            ODRow(start: .page, label: "show app in",
                  note: presentation == .background ? "open OpenDisplay again to see this sheet." : nil, height: Self.row) {
                ODKeyGroup(label: "show app in", options: [(.menuBar, "menu bar"), (.dock, "dock"), (.background, "background")],
                           selection: $presentation)
            }
            ODRow(label: "sounds", height: Self.row) {
                Toggle("sounds", isOn: $sounds).toggleStyle(ODSwitchStyle())
            }
            if let mac = macs.first(where: { $0.id == asking }) {
                ODNotice(title: "shut down \(mac.name)?", text: "an app with unsaved changes can still stop it.",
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
                    ODRow(label: mac.name, height: Self.row) {
                        ODKey("shut down") { asking = mac.id }.accessibilityLabel("shut down \(mac.name)")
                            .focused($key, equals: mac.id)
                    }
                }
            }
            if live > 1 {
                ODRow(note: "\(live) devices.", height: Self.row) {
                    ODKey("disconnect all") { act(.disconnectAll) }
                }
            }
            ODRow(label: "logs", note: "stay on this mac until you share them.", height: Self.row) {
                ODKey("show in Finder") { act(.showLogs) }.accessibilityLabel("show logs in Finder")
            }
            ODRow(label: "version \(version)", height: Self.row) {
                ODKey("check for updates…") { act(.checkForUpdates) }.disabled(!canCheckForUpdates)
            }
            ODRow(note: quitNote, height: Self.row) {
                ODKey("quit") { act(.quit) }
            }
        }
        .onChange(of: asking) { old, new in if new == nil { key = old } }
        // A mac that left and came back must not find the question still open.
        .onChange(of: macs.map(\.id)) { if let asking, !macs.contains(where: { $0.id == asking }) { self.asking = nil } }
    }
}
