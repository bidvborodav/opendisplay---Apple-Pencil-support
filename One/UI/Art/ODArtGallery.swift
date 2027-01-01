#if DEBUG
import SwiftUI

/// The small drawings, to compare with the manual.
struct ODPartGallery: View {
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach([false, true], id: \.self) { new in
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(72), spacing: 9), count: 5), alignment: .leading, spacing: 8) {
                    ForEach(ODPart.Kind.allCases, id: \.self) { ODPart(kind: $0, isNew: new) }
                }
            }
            LazyVGrid(columns: [GridItem(spacing: 8), GridItem()], spacing: 8) {
                ForEach(ODStepArt.Scene.allCases, id: \.self) { ODStepArt(scene: $0) }
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(ODGesture.Kind.allCases, id: \.self) { ODGesture(kind: $0) }
            }
        }
        .padding(16)
        .background(palette.paper)
    }
}
#endif
