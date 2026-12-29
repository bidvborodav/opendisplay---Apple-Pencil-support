import UIKit

/// The device's own keyboard for the Mac: an invisible text field that passes on what is typed.
final class ScreenKeyboard: UITextView, UITextViewDelegate {
    var onTyping: (Typing) -> Void = { _ in }
    var onOpen: (Bool) -> Void = { _ in }
    private var buffer = TypingBuffer()

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: 1, height: 1), textContainer: nil)
        alpha = 0.01   // a hidden view can't take the keyboard
        isAccessibilityElement = false
        delegate = self
        // The field on the Mac corrects and capitalizes by its own rules.
        autocorrectionType = .no
        autocapitalizationType = .none
        spellCheckingType = .no
        smartQuotesType = .no
        smartDashesType = .no
        smartInsertDeleteType = .no
        inputAccessoryView = keyBar()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// The person went on somewhere else: later corrections must not reach back to the old place.
    func startAfresh() {
        guard !text.isEmpty else { return }
        unmarkText()
        passOn()
        text = ""
        buffer.reset()
    }

    private func passOn() { buffer.update(to: text).forEach(onTyping) }

    func textViewDidChange(_ textView: UITextView) {
        guard markedTextRange == nil else { return }   // still composing
        passOn()
        if text.contains(where: \.isNewline) { startAfresh() }
    }

    override func deleteBackward() {
        if text.isEmpty { onTyping(.key(.delete)) } else { super.deleteBackward() }
    }

    func textViewDidBeginEditing(_ textView: UITextView) { onOpen(true) }

    func textViewDidEndEditing(_ textView: UITextView) {
        startAfresh()
        onOpen(false)
    }

    // MARK: Keys that the device's keyboard lacks

    private func keyBar() -> UIToolbar {
        func item(_ image: String, _ label: String, _ action: @escaping () -> Void) -> UIBarButtonItem {
            let item = UIBarButtonItem(title: nil, image: UIImage(systemName: image),
                                       primaryAction: UIAction { _ in action() })
            item.image = UIImage(systemName: image)
            item.accessibilityLabel = label
            return item
        }
        func key(_ image: String, _ label: String, _ key: Typing.Key) -> UIBarButtonItem {
            item(image, label) { [weak self] in
                self?.startAfresh()
                self?.onTyping(.key(key))
            }
        }
        let bar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        bar.autoresizingMask = .flexibleWidth
        bar.items = [
            key("escape", "Escape", .escape),
            key("arrow.right.to.line", "Tab", .tab),
            .flexibleSpace(),
            key("arrow.left", "Left", .left),
            key("arrow.up", "Up", .up),
            key("arrow.down", "Down", .down),
            key("arrow.right", "Right", .right),
            .flexibleSpace(),
            item("keyboard.chevron.compact.down", "Hide Keyboard") { [weak self] in _ = self?.resignFirstResponder() },
        ]
        return bar
    }
}

/// Opens the keyboard, and moves the picture up so that the place touched last stays in view.
final class KeyboardControl: ObservableObject {
    @Published private(set) var isOpen = false
    /// How far the picture moves up, in points.
    @Published private(set) var shift: CGFloat = 0
    let field = ScreenKeyboard()
    /// Where the last finger landed, from the top of the picture's view.
    var lastTouch: CGFloat = 0

    init() {
        field.onOpen = { [weak self] open in self?.isOpen = open }
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardMoves),
                                               name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    func open() { field.becomeFirstResponder() }

    @objc private func keyboardMoves(_ note: Notification) {
        guard let window = field.window,
              let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let keyboard = window.convert(frame, from: window.screen.coordinateSpace)
        shift = Self.shift(for: lastTouch, height: window.bounds.height, keyboardTop: keyboard.minY)
    }

    static func shift(for touch: CGFloat, height: CGFloat, keyboardTop: CGFloat) -> CGFloat {
        let covered = max(0, height - keyboardTop)
        return min(max(0, touch + 60 - keyboardTop), covered)
    }
}
