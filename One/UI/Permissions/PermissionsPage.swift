import SwiftUI

/// Page 3: what macOS must allow.
struct PermissionsPage: View {
    let answers: [OnePermission: PermissionAnswer]
    /// Still off after the person came back from macOS.
    var tried: Set<OnePermission> = []
    var os = ProcessInfo.processInfo.operatingSystemVersion
    /// The name in the lists of System Settings.
    let appName: String
    let act: (OnePermission, PermissionKey) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODHead(number: "3", title: "permissions") {}
            Text("macOS asks you to allow three things. OpenDisplay checks them for you.")
                .od(.body).foregroundStyle(palette.ink)
                .frame(maxWidth: .infinity, minHeight: ODSize.sentence, alignment: .topLeading)
                .padding(.bottom, ODSpace.s3)
            let next = OnePermission.next(answers)
            HStack(alignment: .top, spacing: ODSpace.s3) {
                ForEach(Array(OnePermission.allCases.enumerated()), id: \.element) { at, permission in
                    VStack(alignment: .leading, spacing: ODSpace.label) {
                        PermissionArt(permission: permission)
                        HStack(spacing: ODSpace.label) {
                            ODCallout(number: at + 1, active: permission == next)
                            Text(permission.does).od(.note).foregroundStyle(palette.ink).lineLimit(1).fixedSize()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(at + 1). \(permission.does)")
                    .accessibilityAddTraits(.isStaticText)
                }
            }
            .padding(.bottom, ODSpace.s4)
            ForEach(Array(OnePermission.allCases.enumerated()), id: \.element) { at, permission in
                PermissionRow(number: at + 1, isNext: permission == next, optional: permission == .accessibility,
                              words: PermissionWords(permission, answers[permission] ?? .missing, tried: tried.contains(permission),
                                                     os: os, appName: appName)) {
                    act(permission, $0)
                }
            }
        }
    }
}

/// What a permission does, between this mac and a device. What it adds is filled with `press`.
private struct PermissionArt: View {
    let permission: OnePermission

    var body: some View {
        ODDrawing(118, 68, origin: CGPoint(x: 2, y: 8)) { pen in
            let palette = pen.palette, new = ODPen(pen.context, palette, ink: palette.onRole)
            pen.mac(CGRect(x: 8, y: 24, width: 46, height: 30), fill: palette.tx, here: true)
            pen.line(Path(x: 80, y: 34, w: 36, h: 22, r: 5), fill: palette.paper)
            pen.line(Path(x: 83.5, y: 37.5, w: 29, h: 15, r: 2), fill: permission == .localNetwork ? palette.press : palette.rx)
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

/// One permission with its key. Only the next one has the `press` key and lists its steps. An optional one never has it.
struct PermissionRow: View {
    var number: Int?
    /// Another row on the page has a number: keep its column.
    var inset = false
    let isNext: Bool
    var optional = false
    let words: PermissionWords
    let act: (PermissionKey) -> Void
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ODRow(number: number, label: words.name, note: words.note, active: isNext, inset: inset) {
                if let key = words.key {
                    ODKey(key.rawValue, kind: isNext && !optional ? .press : .plain) { act(key) }
                        .accessibilityLabel("\(key.rawValue), \(words.name)")
                } else {
                    Path(svg: "M4 13l5 6L20 5").applying(.init(scaleX: 0.75, y: 0.75))
                        .stroke(palette.ink, style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
                        .frame(width: ODSize.tick, height: ODSize.tick)
                        .padding(.trailing, ODSpace.label)
                        .accessibilityElement()
                        .accessibilityLabel("allowed, \(words.name)")
                        .accessibilityAddTraits(.isStaticText)
                }
            }
            if isNext, !words.steps.isEmpty {
                VStack(alignment: .leading, spacing: ODSpace.s1) {
                    ForEach(Array(words.steps.enumerated()), id: \.offset) { at, step in
                        HStack(alignment: .top, spacing: 0) {
                            Text("\(at + 1). ").od(.plain, medium: true).frame(width: 52, alignment: .trailing)
                            Text(step).od(.plain).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(at + 1). \(step)")
                        .accessibilityAddTraits(.isStaticText)
                    }
                }
                .foregroundStyle(palette.ink)
                .padding(.bottom, ODSpace.s3)
            }
            if let reset = words.reset {
                HStack(spacing: ODSpace.s3) {
                    Text(reset).od(.note)
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ODKey(PermissionKey.resetEntry.rawValue) { act(.resetEntry) }
                        .accessibilityLabel("\(PermissionKey.resetEntry.rawValue), \(words.name)")
                }
                .padding(.leading, number == nil && !inset ? 0 : 32)
                .padding(.bottom, ODSpace.s3)
            }
        }
    }
}
