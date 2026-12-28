import XCTest

final class TouchHelperTests: XCTestCase {
    private func finger(_ id: Int, _ x: Double = 0.5, _ y: Double = 0.5) -> TouchFinger { .init(id: id, x: x, y: y) }

    // MARK: Lines

    func testALineListsEveryFinger() {
        XCTAssertEqual(TouchFinger.parse("7,0.25,0.5 900,1,0"), [finger(7, 0.25, 0.5), finger(900, 1, 0)])
        XCTAssertEqual(TouchFinger.parse(""), [], "an empty line lifts all")
    }

    func testABrokenLineIsRefusedAsAWhole() {
        for line in ["7", "7,0.5", "x,0.5,0.5", "7,nan,0.5", "7,0.5,inf", "7,0.5,0.5 8", "7,0.1,0.1 7,0.2,0.2"] {
            XCTAssertNil(TouchFinger.parse(line), line)
        }
    }

    // MARK: Places

    func testAFingerKeepsItsPlaceUntilItLifts() {
        var places = TouchPlaces()
        XCTAssertEqual(places.update([finger(70), finger(80)]).map(\.id), [0, 1])
        let next = places.update([finger(80, 0.1, 0.2)])
        XCTAssertEqual(next, [.init(id: 1, x: 0.1, y: 0.2), .init(id: 0, down: false, x: 0.5, y: 0.5)])
        XCTAssertEqual(places.update([finger(80), finger(90)]).map(\.id), [1, 0], "a free place is used again")
    }

    func testALiftIsSentOnceWhereTheFingerWas() {
        var places = TouchPlaces()
        _ = places.update([finger(1, 0.3, 0.4)])
        XCTAssertEqual(places.update([]), [.init(id: 0, down: false, x: 0.3, y: 0.4)])
        XCTAssertEqual(places.update([]), [])
    }

    func testAPlaceIsNotReusedInTheReportThatFreesIt() {
        var places = TouchPlaces()
        _ = places.update([finger(1)])
        XCTAssertEqual(places.update([finger(2)]), [.init(id: 1, x: 0.5, y: 0.5), .init(id: 0, down: false, x: 0.5, y: 0.5)])
    }

    func testAnEleventhFingerIsIgnored() {
        var places = TouchPlaces()
        let ten = (1...10).map { finger($0) }
        _ = places.update(ten)
        XCTAssertEqual(places.update(ten + [finger(11)]).map(\.id), Array(0...9))
        XCTAssertEqual(places.update(ten + [finger(11)]).filter { !$0.down }, [])
        // Ten lift and ten land at once: no report holds more than ten.
        XCTAssertEqual(places.update((21...30).map { finger($0) }).count, 10)
    }

    // MARK: Report

    func testAnEmptyReportKeepsThePlacesApart() {
        let report = TouchReport.pack([])
        XCTAssertEqual(report.count, 62)
        XCTAssertTrue((0..<10).allSatisfy { report[1 + $0 * 6] == 0 && report[2 + $0 * 6] == UInt8($0) })
        XCTAssertEqual(report.last, 0)
    }

    func testPositionsReachTheEndsAndAreClamped() {
        let report = TouchReport.pack([.init(id: 0, x: 0, y: 1), .init(id: 3, x: 2, y: -1)])
        XCTAssertEqual(Array(report[1...6]), [7, 0, 0, 0, 0xFF, 0x7F])
        XCTAssertEqual(Array(report[19...24]), [7, 3, 0xFF, 0x7F, 0, 0])
        XCTAssertEqual(report.last, 2)
    }

    func testALiftKeepsItsPosition() {
        let down = TouchReport.pack([.init(id: 1, x: 0.5, y: 0.25)])
        let up = TouchReport.pack([.init(id: 1, down: false, x: 0.5, y: 0.25)])
        XCTAssertEqual(up[7], 0b100)
        XCTAssertEqual(Array(up[9...12]), Array(down[9...12]))
        XCTAssertEqual(up.last, 1)
    }

    func testEveryCollectionOfTheDescriptorIsClosed() {
        XCTAssertEqual(TouchReport.descriptor.filter { $0 == 0xA1 }.count, 11)
        XCTAssertEqual(TouchReport.descriptor.filter { $0 == 0xC0 }.count, 11)
    }

    /// WindowServer crashes on a display UUID that is not one.
    func testAMalformedUUIDIsRefused() {
        XCTAssertNotNil(TouchReport.checkedUUID("37D8832A-2D66-02CA-B9F7-8F30A301B230"))
        for text in ["", "37D8832A", "37D8832A-2D66-02CA-B9F7-8F30A301B23Z"] {
            XCTAssertNil(TouchReport.checkedUUID(text), text)
        }
    }
}
