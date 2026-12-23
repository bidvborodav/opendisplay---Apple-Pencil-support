import SwiftUI
import Sparkle

struct ReceiverContentView: View {
    /// Fixed panel size; the window is built to it and is not resizable.
    static let size = CGSize(width: 440, height: 620)

    @ObservedObject var controller: ReceiverController
    let updater: SPUStandardUpdaterController?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("OpenDisplay Receiver")
                        .font(.title3.bold())
                    Text("This Mac as an extra display for another Mac")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(16)

            Divider()

            Form {
                ReceiverSections(controller: controller)
            }
            .groupedFormStyle()

            Divider()

            HStack(spacing: 8) {
                Circle()
                    .fill(controller.connected ? Color.green : Color.secondary.opacity(0.5))
                    .frame(width: 9, height: 9)
                Text(controller.connected ? "Receiving from a Mac" : "Waiting for a Mac to connect")
                    .font(.callout)
                    .lineLimit(1)
                Spacer()
                Button("Logs") { Log.revealInFinder() }
                    .controlSize(.small)
                    .help("Reveal the OpenDisplay Receiver log files in Finder")
                if let updater {
                    CheckForUpdatesView(updater: updater)
                }
                Button("Quit") { NSApp.terminate(nil) }
                    .controlSize(.small)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

extension View {
    /// `.formStyle(.grouped)` where it exists (macOS 13); the default form on
    /// macOS 12 is the same content in the older flat layout.
    @ViewBuilder
    func groupedFormStyle() -> some View {
        if #available(macOS 13, *) {
            formStyle(.grouped)
        } else {
            self
        }
    }
}
