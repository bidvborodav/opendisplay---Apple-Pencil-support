#if DEBUG
import SwiftUI

/// The main figure in every state, to compare with the manual.
struct ODFigureGallery: View {
    var link = DeviceLink.cable
    @State private var active: Int? = 1
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(TransmitterState.allCases, id: \.self) { state in
                ODStateMark(state)
                ODFigure(state, receiver: "Spare Mac", link: link)
            }
            ForEach(ReceiverState.allCases, id: \.self) { state in
                ODStateMark(state)
                ODFigure(state, sender: "Studio Mac", link: link)
            }
            ODFigure(.extending, receiver: "a screen", link: link,
                     callouts: [.init(number: 1, place: .link, label: "link"), .init(number: 2, place: .screen, label: "screen")],
                     active: active, onCallout: { active = $0 })
            ODFigure(.receiving, sender: "Studio Mac", link: link,
                     callouts: [.init(number: 3, place: .name, label: "name"), .init(number: 4, place: .picture, label: "picture")],
                     active: active, onCallout: { active = $0 })
            ODFigure(.receiving, sender: "Studio Mac", link: link, windowed: true,
                     callouts: [.init(number: 5, place: .edge, label: "push here")],
                     active: active, onCallout: { active = $0 })
            ODFigure(.extending, receiver: "Spare Mac", link: link, size: "1512 × 950")
            ODFigure(.receiving, sender: "Alexandra's 16-inch MacBook Pro in the studio", link: link)
        }
        .padding(16)
        .background(palette.paper)
    }
}

/// The other devices and the small drawings, to compare with the manual.
struct ODPartGallery: View {
    @Environment(\.odPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // A lazy grid drops cells whose ids repeat, so each kind has its own.
            ForEach([DeviceKind.ipad, .iphone, .android, .pc], id: \.self) { kind in
                LazyVGrid(columns: [GridItem(spacing: 8), GridItem()], spacing: 8) {
                    ForEach([TransmitterState.idle, .starting, .extending, .mirroring, .asleep, .failed], id: \.self) {
                        ODFigure($0, receiver: "Tablet", kind: kind)
                    }
                }
            }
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
