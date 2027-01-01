import Combine
import SwiftUI

/// Speaks each change once, on every page. A page must not do it: the window and the menu bar can both show one.
@MainActor
enum Announcer {
    private static var watch: AnyCancellable?

    static func start(_ mode: AppMode) {
        switch mode {
        case .transmitter:
            var news = DeviceNews()
            watch = TransmitterModel.shared.$devices.sink { say(news.next($0)) }
        case .receiver:
            watch = ReceiverController.shared.$facts
                .map { ReceiverState($0).spoken(ReceiverSheet.listedName, otherIsOld: $0.outdated == .otherMac) }
                .removeDuplicates().dropFirst().sink { say($0) }
        }
    }

    /// Silent while the person works in another app.
    private static func say(_ text: String?) {
        guard let text, NSApp.keyWindow != nil else { return }
        // The sound of the same change starts in this turn of the main queue.
        DispatchQueue.main.async {
            DispatchQueue.main.asyncAfter(deadline: .now() + Sounds.remaining) {
                AccessibilityNotification.Announcement(text).post()
            }
        }
    }
}
