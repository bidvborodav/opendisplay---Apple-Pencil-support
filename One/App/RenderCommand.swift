#if DEBUG
import SwiftUI

enum RenderTheme: String { case paper, night, contrast }

private struct RenderThemeKey: EnvironmentKey { static let defaultValue: RenderTheme? = nil }

extension EnvironmentValues {
    /// Set only while rendering; slice F's colours honour it.
    var renderTheme: RenderTheme? {
        get { self[RenderThemeKey.self] }
        set { self[RenderThemeKey.self] = newValue }
    }
}

/// `-render <view> <paper|night|contrast> <file.png>` writes a view at 440 pt and exits.
enum RenderCommand {
    /// Each slice adds its views here.
    @MainActor static var views: [String: () -> AnyView] {
        ["blank": { AnyView(Color.clear.frame(height: 40)) }]
    }

    static func runIfAsked() -> Bool {
        let args = CommandLine.arguments
        guard let at = args.firstIndex(of: "-render"), args.count > at + 3,
              let theme = RenderTheme(rawValue: args[at + 2]) else { return false }
        MainActor.assumeIsolated {
            guard let view = views[args[at + 1]] else { return print("no view \(args[at + 1])") }
            let renderer = ImageRenderer(content: view()
                .frame(width: 440)
                .environment(\.renderTheme, theme)
                .environment(\.colorScheme, theme == .night ? .dark : .light))
            renderer.scale = 2
            guard let image = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
            else { return print("render failed") }
            do { try png.write(to: URL(fileURLWithPath: args[at + 3])) } catch { print(error) }
        }
        return true
    }
}
#endif
