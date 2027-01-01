import SwiftUI

/// Page 2: what macOS must allow.
struct PermissionsPage: View {
    let answers: [OnePermission: PermissionAnswer]
    /// Still off after the person came back from macOS.
    var tried: Set<OnePermission> = []
    var os = ProcessInfo.processInfo.operatingSystemVersion
    /// The name in the lists of System Settings.
    let appName: String
    let act: (OnePermission, PermissionKey) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODTabHead("permissions")
            let next = OnePermission.next(answers)
            VStack(spacing: ODSpace.s3) {
                ForEach(Array(OnePermission.allCases.enumerated()), id: \.element) { at, permission in
                    let answer = answers[permission] ?? .missing
                    PermissionCard(number: at + 1, permission: permission, answer: answer, isNext: permission == next,
                                   words: PermissionWords(permission, answer, tried: tried.contains(permission), os: os, appName: appName)) {
                        act(permission, $0)
                    }
                }
            }
        }
    }
}

/// One permission: what it does, drawn and in words, and its key. The key stays above the steps, so it never drops out of sight.
private struct PermissionCard: View {
    private static let art: CGFloat = 148, height: CGFloat = 136
    let number: Int
    let permission: OnePermission
    let answer: PermissionAnswer
    let isNext: Bool
    let words: PermissionWords
    let act: (PermissionKey) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        let help = PermissionHelp(isNext: isNext, words: words, act: act)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                PermissionArt(permission: permission, look: answer.look)
                    .padding(.horizontal, ODSpace.s1)
                    .frame(width: Self.art)
                    .frame(maxHeight: .infinity)
                    .background(palette.panel)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: ODSpace.s2) {
                    HStack(spacing: ODSpace.s2) {
                        ODCallout(number: number, active: isNext).accessibilityHidden(true)
                        Text(words.name).od(.label).foregroundStyle(palette.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel("\(words.name), \(answer.spoken)")
                        if words.key == nil { ODTick().accessibilityHidden(true) }
                    }
                    Text(words.note).od(.plain).foregroundStyle(palette.muted)
                    if let key = words.key {
                        PermissionKeyButton(key: key, name: words.name, isMain: isNext && !permission.isOptional, act: act)
                    }
                }
                .padding(.vertical, ODSpace.s3)
                .padding(.horizontal, ODSpace.s3 + ODStroke.ring)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: Self.height - 2 * ODStroke.hair)
            .fixedSize(horizontal: false, vertical: true)
            if !help.isEmpty {
                help
                    .padding(.horizontal, ODSpace.s3 + ODStroke.ring)
                    .padding(.vertical, ODSpace.s3)
                    .overlay(alignment: .top) { palette.line.frame(height: ODStroke.hair) }
            }
        }
        .padding(ODStroke.hair)
        .clipShape(RoundedRectangle(cornerRadius: ODRadius.key))
        .overlay { RoundedRectangle(cornerRadius: ODRadius.key).strokeBorder(palette.ink, lineWidth: ODStroke.hair) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(words.name)
    }
}

/// What a permission does, between this mac and a device. In colour once it is allowed, dashed while it is off, and a plain
/// outline when macOS does not say.
private struct PermissionArt: View {
    let permission: OnePermission
    let look: PermissionAnswer.Look

    var body: some View {
        ODDrawing(118, 68, origin: CGPoint(x: 2, y: 8)) { pen in
            let palette = pen.palette, new = ODPen(pen.context, palette, ink: palette.onRole)
            let on = look == .on
            pen.mac(CGRect(x: 8, y: 24, width: 46, height: 30), fill: on ? palette.tx : nil, look: look == .off ? .absent : .empty, here: on)
            let device = Path(x: 80, y: 34, w: 36, h: 22, r: 5), glass = Path(x: 83.5, y: 37.5, w: 29, h: 15, r: 2)
            guard on else {
                for part in [device, glass] {
                    pen.line(part, stroke: look == .off ? palette.edge : nil, dash: look == .off ? ODStroke.absentDash : [])
                }
                return
            }
            pen.line(device, fill: palette.paper)
            pen.line(glass, fill: permission == .localNetwork ? palette.press : palette.rx)
            switch permission {
            case .localNetwork:
                pen.line("M62 26Q70 42 62 58M70 18Q83.5 42 70 66", dash: [1, 5])
            case .screenRecording:
                pen.line("M60 44h13M69 40l4 4l-4 4")
                new.line(Path(x: 18, y: 33, w: 17, h: 12, r: 1.5), fill: palette.press)
                new.line(Path(x: 88, y: 40.5, w: 11, h: 8, r: 1.5), fill: palette.press)
            case .accessibility:
                pen.line("M73 44h-13M64 40l-4 4l4 4")
                new.line(Path(ellipseIn: CGRect(x: 92.5, y: 39.5, width: 11, height: 11)), fill: palette.press)
                new.line(Path(svg: "M24 32v15l4 -3.6h5.4z"), fill: palette.press)
            }
        }
    }
}

/// Allowed.
struct ODTick: View {
    @Environment(\.odPalette) private var palette

    var body: some View {
        ODDrawing(24, 24) { $0.line(Path(svg: "M4 13l5 6L20 5"), width: ODStroke.mark) }
            .frame(width: ODSize.tick)
            .help("allowed")
    }
}

private struct PermissionKeyButton: View {
    let key: PermissionKey
    let name: String
    let isMain: Bool
    let act: (PermissionKey) -> Void

    var body: some View {
        ODKey(key.rawValue, kind: isMain ? .press : .plain) { act(key) }.accessibilityLabel("\(key.rawValue), \(name)")
    }
}

/// The steps of the permission in hand, and the line about an old entry.
private struct PermissionHelp: View {
    private static let number: CGFloat = 18
    let isNext: Bool
    let words: PermissionWords
    let act: (PermissionKey) -> Void
    @Environment(\.odPalette) private var palette

    var isEmpty: Bool { steps.isEmpty && words.reset == nil }
    private var steps: [String] { isNext ? words.steps : [] }

    var body: some View {
        VStack(alignment: .leading, spacing: ODSpace.s2) {
            if !steps.isEmpty {
                VStack(alignment: .leading, spacing: ODSpace.s1) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { at, step in
                        HStack(alignment: .top, spacing: 0) {
                            Text("\(at + 1).").od(.plain, medium: true).frame(width: Self.number, alignment: .leading)
                            Text(step).od(.plain).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(at + 1). \(step)")
                        .accessibilityAddTraits(.isStaticText)
                    }
                }
                .foregroundStyle(palette.ink)
            }
            if let reset = words.reset {
                Text(reset).od(.plain).foregroundStyle(palette.muted)
                PermissionKeyButton(key: .resetEntry, name: words.name, isMain: false, act: act)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One permission in the options of page 1. `isNext` shows its steps and fills its key.
struct PermissionRow: View {
    let isNext: Bool
    let words: PermissionWords
    /// Another row has a number: keep its column.
    var inset = true
    let act: (PermissionKey) -> Void

    var body: some View {
        let help = PermissionHelp(isNext: isNext, words: words, act: act)
        VStack(alignment: .leading, spacing: 0) {
            // A tick needs no reason.
            ODRow(label: words.name, note: words.key == nil ? nil : words.note, inset: inset) {
                if let key = words.key {
                    PermissionKeyButton(key: key, name: words.name, isMain: isNext, act: act)
                } else {
                    ODTick()
                        .padding(.trailing, ODSpace.label)
                        .accessibilityElement()
                        .accessibilityLabel("allowed, \(words.name)")
                        .accessibilityAddTraits(.isStaticText)
                }
            }
            if !help.isEmpty {
                help
                    .padding(.leading, inset ? ODSize.callout + ODSpace.s3 : 0)
                    .padding(.bottom, ODSpace.s3)
            }
        }
    }
}
