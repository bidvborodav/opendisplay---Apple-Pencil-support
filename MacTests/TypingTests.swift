import CoreGraphics
import XCTest

final class TypingTests: XCTestCase {
    private var buffer = TypingBuffer()

    func testOnlyWhatIsNewIsTyped() {
        XCTAssertEqual(buffer.update(to: "h"), [.text("h")])
        XCTAssertEqual(buffer.update(to: "hi there"), [.text("i there")])
        XCTAssertEqual(buffer.update(to: "hi there"), [])
    }

    func testACorrectionDeletesBackToTheChange() {
        _ = buffer.update(to: "I sea")
        XCTAssertEqual(buffer.update(to: "I see"), [.key(.delete), .text("e")])
        XCTAssertEqual(buffer.update(to: ""), Array(repeating: .key(.delete), count: 5))
    }

    func testLanguagesAndEmojiCountAsTheCharactersAPersonSees() {
        for text in ["ї", "ß", "日本", "한", "👩‍👩‍👧", "🇺🇦", "é"] {
            var buffer = TypingBuffer()
            XCTAssertEqual(buffer.update(to: text), [.text(text)])
            XCTAssertEqual(buffer.update(to: ""), Array(repeating: .key(.delete), count: text.count), text)
        }
    }

    func testReturnAndTabAreKeys() {
        XCTAssertEqual(buffer.update(to: "a\tb\n"), [.text("a"), .key(.tab), .text("b"), .key(.return)])
    }

    func testAfterAResetTheOldTextStays() {
        _ = buffer.update(to: "old")
        buffer.reset()
        XCTAssertEqual(buffer.update(to: "new"), [.text("new")])
    }

    // MARK: The message

    func testTheMessage() throws {
        for typing in [Typing.text("Привіт 👋")] + Typing.Key.allCases.map(Typing.key) {
            let json = try JSONSerialization.data(withJSONObject: typing.message)
            let message = try XCTUnwrap(JSONSerialization.jsonObject(with: json) as? [String: Any])
            XCTAssertEqual(message["type"] as? String, "typing")
            XCTAssertEqual(Typing(message: message), typing)
        }
    }

    func testAMalformedMessageIsIgnored() {
        XCTAssertNil(Typing(message: [:]))
        XCTAssertNil(Typing(message: ["text": ""]))
        XCTAssertNil(Typing(message: ["text": 5]))
        XCTAssertNil(Typing(message: ["key": "power"]))
    }

    // MARK: On the Mac

    private func text(_ event: CGEvent) -> String {
        var count = 0
        var units = [UniChar](repeating: 0, count: 40)
        event.keyboardGetUnicodeString(maxStringLength: 40, actualStringLength: &count, unicodeString: &units)
        return String(utf16CodeUnits: units, count: count)
    }

    func testEveryCharacterGoesDownAndUp() {
        let events = InputInjector.keyEvents(for: .text("ї👩‍👩‍👧 a"), source: nil)
        XCTAssertEqual(events.map(text), ["ї", "ї", "👩‍👩‍👧", "👩‍👩‍👧", " ", " ", "a", "a"])
        XCTAssertEqual(events.map(\.type), Array(repeating: [.keyDown, .keyUp], count: 4).flatMap { $0 })
        XCTAssertTrue(events.allSatisfy { $0.flags.isDisjoint(with: [.maskCommand, .maskControl, .maskAlternate, .maskShift]) })
    }

    func testEveryKeyGoesDownAndUp() {
        var codes = Set<Int64>()
        for key in Typing.Key.allCases {
            let events = InputInjector.keyEvents(for: .key(key), source: nil)
            XCTAssertEqual(events.map(\.type), [.keyDown, .keyUp])
            codes.insert(events[0].getIntegerValueField(.keyboardEventKeycode))
        }
        XCTAssertEqual(codes, [36, 51, 48, 53, 123, 124, 125, 126])
    }
}
