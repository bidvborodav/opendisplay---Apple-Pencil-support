import AppKit
import Carbon.HIToolbox
import XCTest

final class PageKeyTests: XCTestCase {
    private func page(_ code: Int, _ held: NSEvent.ModifierFlags = [], typing: Bool = false, of count: Int = 4) -> Int? {
        PageKey.page(for: UInt16(code), held, isTyping: typing, count: count)
    }

    func testANumberTurnsToItsPage() {
        XCTAssertEqual([kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4].map { page($0) }, [1, 2, 3, 4])
        XCTAssertEqual(page(kVK_ANSI_Keypad3, .numericPad), 3)
        XCTAssertEqual(page(kVK_ANSI_2, .capsLock), 2)
        XCTAssertNil(page(kVK_ANSI_4, of: 3), "a receiver has three pages")
        XCTAssertNil(page(kVK_ANSI_1, of: 0), "page 0 has no tabs")
        XCTAssertNil(page(kVK_ANSI_5))
        XCTAssertNil(page(kVK_ANSI_A))
    }

    func testInATextFieldOnlyCommandTurnsThePage() {
        XCTAssertNil(page(kVK_ANSI_2, typing: true), "a mac can be named Studio 2")
        XCTAssertEqual(page(kVK_ANSI_2, .command, typing: true), 2)
    }

    func testOtherShortcutsAreLeftAlone() {
        for held in [NSEvent.ModifierFlags.shift, .option, .control, [.command, .shift]] { XCTAssertNil(page(kVK_ANSI_1, held)) }
    }

    func testPagesKeepTheirNames() {
        XCTAssertEqual(TransmitterPage.names, ["connect", "picture", "permissions", "app"])
        XCTAssertEqual(ReceiverPage.names, ["receive", "control", "app"])
    }
}
