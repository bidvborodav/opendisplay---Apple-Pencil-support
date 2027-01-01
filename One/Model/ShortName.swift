import Foundation

extension String {
    /// Cut in the middle, because names often differ at the end. The whole name stands in the options, in the hover tip
    /// and for VoiceOver.
    func short(_ most: Int = 24) -> String {
        guard count > most else { return self }
        let kept = most - 1, start = (kept + 1) / 2
        func trimmed(_ part: Substring) -> String { part.trimmingCharacters(in: .whitespaces) }
        return trimmed(prefix(start)) + "…" + trimmed(suffix(kept - start))
    }
}
