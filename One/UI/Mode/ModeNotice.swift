import SwiftUI

/// Asks before a switch that ends a picture.
struct ModeNotice: View {
    let wanted: AppMode
    let stay: () -> Void
    let go: () -> Void

    var body: some View {
        ODNotice(title: "switch to \(wanted.rawValue)?", text: wanted.switchWarning, onCancel: stay) {
            ODKey("stay", action: stay)
            ODKey("end and switch", kind: .fault, action: go)
        }
    }
}
