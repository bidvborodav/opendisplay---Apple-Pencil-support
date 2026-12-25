import SwiftUI

/// The pages in the View menu, with their keys.
struct PageCommands: Commands {
    var body: some Commands {
        CommandGroup(before: .toolbar) {
            switch AppMode.stored() {
            case .transmitter: items(TransmitterPage.self) { TransmitterModel.shared.turn(to: $0) }
            case .receiver: items(ReceiverPage.self) { ReceiverPages.shared.page = $0 }
            case nil: EmptyView()
            }
        }
    }

    private func items<Page: SheetPage & Hashable>(_ pages: Page.Type, turn: @escaping (Page) -> Void) -> some View {
        ForEach(Array(Page.allCases), id: \.self) { page in
            Button("\(page)") {
                // The keys belong to the sheet. With another window in front, only a click on the item counts.
                guard MainWindow.isKey || NSApp.currentEvent?.type != .keyDown else { return }
                turn(page)
                MainWindow.show()
            }
            .keyboardShortcut(KeyEquivalent(Character("\(page.rawValue)")))
        }
    }
}
