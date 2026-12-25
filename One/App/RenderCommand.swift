#if DEBUG
import SwiftUI

/// `-render <view> <paper|night|contrast> <file.png>` writes a view at 440 pt and exits.
enum RenderCommand {
    /// Each slice adds its views here.
    @MainActor static var views: [String: () -> AnyView] {
        ["gallery": { AnyView(ODGallery()) },
         "figures": { AnyView(ODFigureGallery()) },
         "figures-wifi": { AnyView(ODFigureGallery(link: .wifi)) },
         "parts": { AnyView(ODPartGallery()) }]
            .merging(ConnectDemo.views) { old, _ in old }
            .merging(PictureDemo.views) { old, _ in old }
            .merging(PermissionsDemo.views) { old, _ in old }
            .merging(AppPageDemo.views) { old, _ in old }
            .merging(ReceiverDemo.views) { old, _ in old }
            .merging(ModeDemo.views) { old, _ in old }
    }

    static func runIfAsked() -> Bool {
        let args = CommandLine.arguments
        guard let at = args.firstIndex(of: "-render"), args.count > at + 3,
              let theme = ODTheme(rawValue: args[at + 2]) else { return false }
        MainActor.assumeIsolated {
            guard let view = views[args[at + 1]] else { return print("no view \(args[at + 1])") }
            let renderer = ImageRenderer(content: view()
                .frame(width: ODSize.sheetWidth)
                .environment(\.odWholeSheet, true)
                .environment(\.odTheme, theme)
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
