import SwiftUI

/// The six text styles of the manual, `subchapter` for a number such as 1.1, and `plain`, the sheet's own 14/20 text
/// inside groups, switches and lists.
enum ODType {
    case chapter, subchapter, title, lead, body, label, plain, note

    fileprivate var spec: (font: String, size: CGFloat, line: CGFloat, tracking: CGFloat) {
        switch self {
        case .chapter: ("Geist-Light", 56, 44, -0.04)
        case .subchapter: ("Geist-Light", 56, 44, 0.01)
        case .title: ("Geist-Regular", 28, 32, -0.02)
        case .lead: ("Geist-Regular", 20, 28, 0)
        case .body: ("Geist-Regular", 15, 22, 0)
        case .label: ("Geist-Medium", 14, 20, 0)
        case .plain: ("Geist-Regular", 14, 20, 0)
        case .note: ("Geist-Regular", 13, 18, 0)
        }
    }
}

/// The width of one line of Geist.
func odTextWidth(_ text: String, size: CGFloat, medium: Bool) -> CGFloat {
    let font = NSFont(name: medium ? "Geist-Medium" : "Geist-Regular", size: size) ?? .systemFont(ofSize: size)
    return (text as NSString).size(withAttributes: [.font: font]).width
}

extension Text {
    /// `medium` is for the few words the manual sets in the heavier weight.
    func od(_ type: ODType, medium: Bool = false) -> some View {
        let spec = type.spec
        // Geist's own line, with ascent and descent rounded as macOS does. The
        // rest of the manual's line height goes between the lines, and half of
        // it above and below.
        let extra = spec.line - (spec.size * 1.005).rounded() - (spec.size * 0.295).rounded()
        let font = Font.custom(medium ? "Geist-Medium" : spec.font, fixedSize: spec.size)
        return self.font(type == .chapter || type == .subchapter ? font : font.monospacedDigit())
            .tracking(spec.tracking * spec.size)
            .lineSpacing(max(0, extra))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, extra / 2)
    }
}
