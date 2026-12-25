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
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                .padding(.bottom, 12)
            let next = OnePermission.next(answers)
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
                    // The note says "allowed" too.
                    Path(svg: "M4 13l5 6L20 5").applying(.init(scaleX: 0.75, y: 0.75))
                        .stroke(palette.ink, style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
                        .frame(width: 18, height: 18)
                        .padding(.trailing, 6)
                        .accessibilityHidden(true)
                }
            }
            if isNext, !words.steps.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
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
                .padding(.bottom, 12)
            }
            if let reset = words.reset {
                HStack(spacing: 12) {
                    Text(reset).od(.note)
                        .foregroundStyle(palette.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ODKey(PermissionKey.resetEntry.rawValue) { act(.resetEntry) }
                        .accessibilityLabel("\(PermissionKey.resetEntry.rawValue), \(words.name)")
                }
                .padding(.leading, number == nil && !inset ? 0 : 32)
                .padding(.bottom, 12)
            }
        }
    }
}
