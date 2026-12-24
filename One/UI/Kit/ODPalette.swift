import SwiftUI

enum ODTheme: String, CaseIterable {
    case paper, night, contrast

    /// `night` already has high contrast, so dark stays dark with Increase
    /// Contrast. The `contrast` theme is a light one.
    init(dark: Bool, contrast: Bool) {
        self = dark ? .night : contrast ? .contrast : .paper
    }
}

/// The colours of the manual (`tokens.json`), by the same names.
struct ODPalette {
    let paper, panel, ink, muted, line, edge, onRole, onPress, fault, focus, focusOnInk: Color
    let tx = Color(hex: 0x009BFF)
    let rx = Color(hex: 0x6EDBFF)
    let press = Color(hex: 0xFFD60A)

    init(_ theme: ODTheme) {
        func pick(_ paper: UInt32, _ night: UInt32, _ contrast: UInt32) -> Color {
            switch theme {
            case .paper: Color(hex: paper)
            case .night: Color(hex: night)
            case .contrast: Color(hex: contrast)
            }
        }
        paper = pick(0xFFFFFF, 0x151515, 0xFFFFFF)
        panel = pick(0xEDF0F1, 0x222425, 0xFFFFFF)
        ink = pick(0x151515, 0xF3F3F0, 0x000000)
        muted = pick(0x5A6062, 0xA6ACAE, 0x2B2B2B)
        line = pick(0xCFD4D5, 0x3C4042, 0x000000)
        edge = pick(0x7A8184, 0x868C8F, 0x000000)
        onRole = pick(0x151515, 0x151515, 0x000000)
        onPress = pick(0x151515, 0x151515, 0x000000)
        fault = pick(0xB8331A, 0xFF8F70, 0x8F1D00)
        focus = pick(0x00629F, 0x62C0FF, 0x003F6B)
        // Not `press` at night: yellow does not show on the light ink.
        focusOnInk = pick(0xFFD60A, 0x151515, 0xFFD60A)
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255,
                  green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

private struct ODThemeKey: EnvironmentKey { static let defaultValue: ODTheme? = nil }

extension EnvironmentValues {
    /// Forces a theme. Only renders set it; the app follows the system.
    var odTheme: ODTheme? {
        get { self[ODThemeKey.self] }
        set { self[ODThemeKey.self] = newValue }
    }

    var odPalette: ODPalette {
        ODPalette(odTheme ?? ODTheme(dark: colorScheme == .dark, contrast: colorSchemeContrast == .increased))
    }
}
