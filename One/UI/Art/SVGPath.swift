import SwiftUI

extension Path {
    /// Reads the path data of the manual's drawings: M L H V C S Q Z, in both cases.
    init(svg: String) {
        self.init()
        let text = Array(svg)
        var at = 0, command: Character = "M", now = CGPoint.zero, start = CGPoint.zero, control: CGPoint?

        func skip() { while at < text.count, text[at] == " " || text[at] == "," { at += 1 } }
        func number() -> CGFloat {
            skip()
            let from = at
            if at < text.count, text[at] == "-" { at += 1 }
            while at < text.count, text[at].isNumber || text[at] == "." { at += 1 }
            return CGFloat(Double(String(text[from..<at])) ?? 0)
        }
        func point() -> CGPoint {
            let origin = command.isLowercase ? now : .zero, x = number(), y = number()
            return CGPoint(x: origin.x + x, y: origin.y + y)
        }

        while true {
            skip()
            guard at < text.count else { return }
            if text[at].isLetter {
                command = text[at]
                at += 1
            } else {
                assert(text[at].isNumber || text[at] == "-" || text[at] == ".", "not path data: \(svg)")
            }
            var smooth: CGPoint?
            switch command.uppercased() {
            case "M":
                now = point()
                start = now
                move(to: now)
                command = command == "m" ? "l" : "L"
            case "L": now = point(); addLine(to: now)
            case "H": now.x = number() + (command == "h" ? now.x : 0); addLine(to: now)
            case "V": now.y = number() + (command == "v" ? now.y : 0); addLine(to: now)
            case "C", "S":
                let first = command.uppercased() == "C" ? point()
                    : control.map { CGPoint(x: 2 * now.x - $0.x, y: 2 * now.y - $0.y) } ?? now
                let second = point(), end = point()
                addCurve(to: end, control1: first, control2: second)
                (now, smooth) = (end, second)
            case "Q":
                let bend = point(), end = point()
                addQuadCurve(to: end, control: bend)
                now = end
            case "Z": closeSubpath(); now = start
            default:
                assertionFailure("unknown command \(command) in \(svg)")
                return
            }
            control = smooth
        }
    }

    /// Starts at the top left and runs clockwise, as in SVG, so that dashes fall in the same places.
    init(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, r: CGFloat) {
        self.init()
        let r = min(r, w / 2, h / 2)
        let corners = [CGPoint(x: x + w, y: y), CGPoint(x: x + w, y: y + h), CGPoint(x: x, y: y + h), CGPoint(x: x, y: y)]
        move(to: CGPoint(x: x + r, y: y))
        for (i, corner) in corners.enumerated() {
            addArc(tangent1End: corner, tangent2End: corners[(i + 1) % 4], radius: r)
        }
        closeSubpath()
    }
}
