import SwiftUI
import XCTest

final class SVGPathTests: XCTestCase {
    private func elements(_ svg: String) -> [Path.Element] {
        var all: [Path.Element] = []
        Path(svg: svg).forEach { all.append($0) }
        return all
    }

    private func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    func testRelativeAndRepeatedCommands() {
        XCTAssertEqual(elements("M10 20l0 17l4.5 -4h.25V5M1 2L3 4 5 6"), [
            .move(to: p(10, 20)), .line(to: p(10, 37)), .line(to: p(14.5, 33)), .line(to: p(14.75, 33)),
            .line(to: p(14.75, 5)), .move(to: p(1, 2)), .line(to: p(3, 4)), .line(to: p(5, 6)),
        ])
    }

    func testSmoothCurveReflectsTheControlPoint() {
        XCTAssertEqual(elements("M176 144C200 144 190 172 204 172S208 144 232 144"), [
            .move(to: p(176, 144)),
            .curve(to: p(204, 172), control1: p(200, 144), control2: p(190, 172)),
            .curve(to: p(232, 144), control1: p(218, 172), control2: p(208, 144)),
        ])
    }

    func testRelativeMoveAfterACurveAndClose() {
        XCTAssertEqual(elements("M14 26q22 -20 44 0m1 1h2z"), [
            .move(to: p(14, 26)), .quadCurve(to: p(58, 26), control: p(36, 6)),
            .move(to: p(59, 27)), .line(to: p(61, 27)), .closeSubpath,
        ])
    }
}
