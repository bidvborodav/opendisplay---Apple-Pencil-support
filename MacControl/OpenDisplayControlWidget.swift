import AppIntents
import SwiftUI
import WidgetKit

@main
struct OpenDisplayControlBundle: WidgetBundle {
    var body: some Widget {
        OpenDisplayControlWidget()
    }
}

struct OpenDisplayControlWidget: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.peetzweg.opensidecar.mac.control.reveal") {
            ControlWidgetButton(action: RevealOpenDisplayIntent()) {
                Label("Reveal OpenDisplay", systemImage: "rectangle.on.rectangle")
            }
        }
        .displayName("Reveal OpenDisplay")
        .description("Brings OpenDisplay's window or menu bar icon to the front.")
    }
}
