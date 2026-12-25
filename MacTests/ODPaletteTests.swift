import AppKit
import SwiftUI
import XCTest

final class ODPaletteTests: XCTestCase {
    func testDarkStaysDarkWithIncreaseContrast() {
        XCTAssertEqual(ODTheme(dark: false, contrast: false), .paper)
        XCTAssertEqual(ODTheme(dark: true, contrast: false), .night)
        XCTAssertEqual(ODTheme(dark: true, contrast: true), .night)
        XCTAssertEqual(ODTheme(dark: false, contrast: true), .contrast)
    }

    func testTextIsReadableInEveryTheme() {
        for theme in ODTheme.allCases {
            let p = ODPalette(theme)
            for ground in [p.paper, p.panel] {
                for text in [p.ink, p.muted, p.fault] {
                    XCTAssertGreaterThanOrEqual(ratio(text, ground), 4.5, "\(theme)")
                }
                for mark in [p.edge, p.focus] {
                    XCTAssertGreaterThanOrEqual(ratio(mark, ground), 3, "\(theme)")
                }
            }
            for fill in [p.tx, p.rx] { XCTAssertGreaterThanOrEqual(ratio(p.onRole, fill), 4.5, "\(theme)") }
            XCTAssertGreaterThanOrEqual(ratio(p.onPress, p.press), 4.5, "\(theme)")
            XCTAssertGreaterThanOrEqual(ratio(p.paper, p.ink), 4.5, "the filled tab, \(theme)")
            XCTAssertGreaterThanOrEqual(ratio(p.focusOnInk, p.ink), 3, "\(theme)")
        }
    }

    /// WCAG contrast ratio.
    private func ratio(_ a: Color, _ b: Color) -> CGFloat {
        func luminance(_ color: Color) -> CGFloat {
            let c = NSColor(color).usingColorSpace(.sRGB)!
            func linear(_ v: CGFloat) -> CGFloat { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
        }
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}
