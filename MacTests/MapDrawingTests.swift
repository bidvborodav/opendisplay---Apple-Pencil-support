import SwiftUI
import XCTest

/// Against the tables in chapter 5 of the manual.
final class MapDrawingTests: XCTestCase {
    private func item(_ id: String, _ state: TransmitterState = .extending, side: DisplayArrangement.Side? = nil,
                      kind: DeviceKind = .mac, link: DeviceLink = .cable) -> DeviceItem {
        DeviceItem(id: id, name: id, kind: kind, link: link, state: state, side: side)
    }

    /// The numbers in path data, whatever way they are written.
    private func numbers(_ path: String) -> [Double] {
        path.split { !"-.0123456789".contains($0) }.compactMap { Double($0) }
    }

    // MARK: cables

    func testOneDeviceHangsInTheMiddle() {
        // b is 231.5, so the middle of the gap is 204.
        XCTAssertEqual(numbers(MapDrawing.cable(.mac, at: .right, .pair).line),
                       [176.5, 178.25, 186.5, 198, 178.25, 192, 206.25, 204, 206.25, 210, 178.25, 221.5, 178.25, 231.5])
        XCTAssertEqual(numbers(MapDrawing.cable(.ipad, at: .right, .pair).line).suffix(2), [142.75, 246.5])
    }

    func testBesideThisMac() {
        XCTAssertEqual(numbers(MapDrawing.cable(.mac, at: .left, .many).line),
                       [106.5, 199.5, 114.5, 158.5, 199.5, 94, 275.5, 138, 275.5, 145.5])
    }

    func testTheRightSideIsTheMirrorOfTheLeft() {
        for (left, right) in [(MapPlace.left, MapPlace.right), (.upperLeft, .upperRight)] {
            for kind in [DeviceKind.mac, .ipad, .iphone, .android, .pc] {
                let a = Path(svg: MapDrawing.cable(kind, at: left, .many).line).boundingRect
                let b = Path(svg: MapDrawing.cable(kind, at: right, .many).line).boundingRect
                XCTAssertEqual(a.minX, 408 - b.maxX, accuracy: 0.01, "\(kind)")
                XCTAssertEqual(a.minY, b.minY, accuracy: 0.01)
                XCTAssertEqual(a.width, b.width, accuracy: 0.01)
            }
        }
    }

    func testTheLanesOfTheCablesFromAboveAre28Apart() {
        func end(_ place: MapPlace) -> Double { numbers(MapDrawing.cable(.mac, at: place, .many).line).suffix(2).first! }
        XCTAssertEqual([end(.upperLeft), end(.above), end(.upperRight)], [164, 216, 244])
    }

    func testAPlugStartsBehindTheEdge() {
        XCTAssertEqual(numbers(MapCable.plug(176.5, 1, 178.25, out: 8, behind: 4, height: 4.5)),
                       [172.5, 176, 183.5, 184.5, 176, 184.5, 177, 179.5, 184.5, 180.5, 183.5, 180.5, 172.5])
    }

    func testOnlyAConnectionHasALine() {
        XCTAssertEqual(TransmitterState.allCases.filter { !$0.hasLink }, [.idle, .ready, .asleep, .failed, .denied])
    }

    // MARK: waves

    func testWavesStandBesideTheDevice() {
        // The port of an iPad on the left is 35.5 from its centre and 14.5 above it.
        XCTAssertEqual(numbers(MapDrawing.waves(.ipad, at: .left, .many)).prefix(2), [103.5, 173.5])
        XCTAssertEqual(numbers(MapDrawing.waves(.ipad, at: .right, .many)).prefix(2), [304.5, 173.5])
    }

    // MARK: numbers

    private func parts(_ pick: MapPick?, _ near: [DeviceItem], extends: Bool = true) -> [MapNumber.Part: MapNumber] {
        MapDrawing.numbers(pick, shown: near, near: near, extends: extends)
    }

    func testNumbersNeedOpenOptionsAndAPicture() {
        XCTAssertTrue(parts(nil, [item("a")]).isEmpty)
        XCTAssertTrue(parts(.me, []).isEmpty)
        XCTAssertTrue(parts(.me, [item("a", .ready)]).isEmpty)
        XCTAssertTrue(parts(.device("a"), [item("a", .failed)]).isEmpty)
        XCTAssertTrue(parts(.device("a"), [item("a")], extends: false).isEmpty, "a mirror has no size of its own")
        XCTAssertEqual(parts(.me, [item("a", .starting)]).count, 2, "they stay while a new mode restarts the screens")
    }

    func testNumbersOfOneDevice() {
        let me = parts(.me, [item("a")])
        XCTAssertEqual(me[.mode]?.centre, CGPoint(x: 204, y: 40))
        XCTAssertEqual(me[.mode]?.ends, [CGPoint(x: 104, y: 118), CGPoint(x: 304, y: 118)])
        XCTAssertEqual(me[.quality]?.ends, [CGPoint(x: 204, y: 206.25)])
        XCTAssertEqual(parts(.me, [item("a", link: .wifi)])[.quality]?.ends, [CGPoint(x: 204, y: 151)])
        XCTAssertEqual(parts(.device("a"), [item("a")])[.size]?.centre, CGPoint(x: 304, y: 40))
    }

    func testNumbersOfSeveral() {
        let two = [item("a"), item("b", kind: .iphone)]
        XCTAssertEqual(parts(.me, two)[.quality]?.centre, CGPoint(x: 318, y: 262))
        XCTAssertEqual(parts(.device("a"), two)[.size]?.ends, [CGPoint(x: 334, y: 170)])
        XCTAssertEqual(parts(.device("b"), two)[.size]?.ends, [CGPoint(x: 74, y: 186)])
    }

    func testQualityPointsAtACableBeforeWaves() {
        XCTAssertEqual(parts(.me, [item("a", link: .wifi), item("b")])[.quality]?.centre.x, 90)
        XCTAssertEqual(parts(.me, [item("a", link: .wifi), item("b", link: .wifi)])[.quality]?.ends.first?.y, 175.5)
    }

    func testQualityEndsOnTheCable() {
        for kind in [DeviceKind.mac, .ipad, .iphone, .android, .pc] {
            let two = [item("x", .ready), item("a", kind: kind)]
            let end = parts(.me, two)[.quality]!.ends[0]
            let cable = Path(svg: MapDrawing.cable(kind, at: .left, .many).line).strokedPath(.init(lineWidth: 1.5))
            XCTAssertTrue(cable.contains(end), "\(kind)")
        }
    }

    func testAboveAndBelowThereIsNoRoom() {
        XCTAssertTrue(parts(.device("a"), [item("a", side: .above), item("b")]).isEmpty)
        XCTAssertNil(parts(.me, [item("a", side: .above), item("b", .ready)])[.quality])
        XCTAssertNotNil(parts(.me, [item("a", side: .above), item("b", .ready)])[.mode])
    }

    // MARK: The lift

    /// The page is 583 high. The options of this mac take 247 of it, and of a phone 196.
    func testOpenOptionsLeaveTheDeviceBelowInSight() {
        let places: [String: MapPlace] = ["phone": .right, "pixel": .below], foot = MapLayout.many.frame(at: .below).maxY
        func top(_ pick: MapPick?) -> CGFloat { MapLift.top(pick, places: places, isMany: true, asks: false) }
        XCTAssertLessThanOrEqual(top(.me) + foot, 583 - 247)
        for id in ["phone", "pixel"] { XCTAssertLessThanOrEqual(top(.device(id)) + foot, 583 - 196) }
        // The row beside this mac stays in sight too.
        for pick in [MapPick.me, .device("phone")] { XCTAssertGreaterThanOrEqual(top(pick) + MapLayout.many.frame(at: .right).minY, 0) }
    }

    func testARowAboveThisMacStaysInSight() {
        let places: [String: MapPlace] = ["phone": .right, "pixel": .below, "pad": .above]
        for pick in [MapPick.me, .device("phone"), .device("pad")] {
            XCTAssertEqual(MapLift.top(pick, places: places, isMany: true, asks: false), 16)
        }
        XCTAssertEqual(MapLift.top(.device("pixel"), places: places, isMany: true, asks: false), -64)
    }

    func testTheLiftWithoutADeviceBelow() {
        XCTAssertEqual(MapLift.top(nil, places: ["pad": .right], isMany: false, asks: false), 118)
        XCTAssertEqual(MapLift.top(.me, places: ["pad": .right], isMany: false, asks: true), 16)
        XCTAssertEqual(MapLift.top(.me, places: ["pad": .right, "mac": .left], isMany: true, asks: true), -64)
    }
}
