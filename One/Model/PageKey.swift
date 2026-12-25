import AppKit
import Carbon.HIToolbox

/// The number of a tab is also its key. By the place of the key, because some layouts need shift for a digit.
enum PageKey {
    private static let digits: [Int: Int] = [
        kVK_ANSI_1: 1, kVK_ANSI_2: 2, kVK_ANSI_3: 3, kVK_ANSI_4: 4,
        kVK_ANSI_Keypad1: 1, kVK_ANSI_Keypad2: 2, kVK_ANSI_Keypad3: 3, kVK_ANSI_Keypad4: 4,
    ]

    /// The page to turn to, of `count` pages. In a text field a plain digit is text, and only ⌘ turns the page.
    static func page(for code: UInt16, _ modifiers: NSEvent.ModifierFlags, isTyping: Bool, count: Int) -> Int? {
        let held = modifiers.intersection([.command, .option, .control, .shift])
        guard held == .command || held.isEmpty && !isTyping, let page = digits[Int(code)], page <= count else { return nil }
        return page
    }
}
