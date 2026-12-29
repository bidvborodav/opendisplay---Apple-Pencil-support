import UIKit

/// The row above the device's keyboard: keys that it lacks.
final class ExtraKeys: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
    private let onKey: (Typing.Key) -> Void
    private let onHide: () -> Void
    private var repeating: Timer?

    init(onKey: @escaping (Typing.Key) -> Void, onHide: @escaping () -> Void) {
        self.onKey = onKey
        self.onHide = onHide
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 56), inputViewStyle: .keyboard)
        let keys = [
            button(title: "esc", label: "Escape", key: .escape),
            button(title: "tab", label: "Tab", key: .tab),
            UIView(),
            button(image: "arrow.left", label: "Left", key: .left),
            button(image: "arrow.up", label: "Up", key: .up),
            button(image: "arrow.down", label: "Down", key: .down),
            button(image: "arrow.right", label: "Right", key: .right),
            UIView(),
            button(image: "keyboard.chevron.compact.down", label: "Hide Keyboard", key: nil),
        ]
        let row = UIStackView(arrangedSubviews: keys)
        row.spacing = 6
        row.translatesAutoresizingMaskIntoConstraints = false
        // The keyboard's own style is see-through on iOS 26 and later.
        let bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemThickMaterial))
        bar.layer.cornerRadius = 14
        bar.layer.cornerCurve = .continuous
        bar.clipsToBounds = true
        bar.translatesAutoresizingMaskIntoConstraints = false
        addSubview(bar)
        bar.contentView.addSubview(row)
        NSLayoutConstraint.activate([
            keys[2].widthAnchor.constraint(equalTo: keys[7].widthAnchor),
            bar.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 4),
            bar.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -4),
            bar.topAnchor.constraint(equalTo: topAnchor),
            bar.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            row.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 4),
            row.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -4),
            row.topAnchor.constraint(equalTo: bar.topAnchor, constant: 4),
            row.heightAnchor.constraint(equalToConstant: 44),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func button(title: String? = nil, image: String? = nil, label: String, key: Typing.Key?) -> UIButton {
        var look = UIButton.Configuration.gray()
        look.title = title
        look.image = image.flatMap { UIImage(systemName: $0) }
        look.baseForegroundColor = .label
        look.background.backgroundColor = UIColor { $0.userInterfaceStyle == .dark ? .systemGray2 : .white }
        look.background.cornerRadius = 9
        look.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4)
        let button = UIButton(configuration: look)
        button.accessibilityLabel = label
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        guard let key else {
            button.addAction(UIAction { [weak self] _ in self?.onHide() }, for: .touchUpInside)
            return button
        }
        button.addAction(UIAction { [weak self] _ in self?.press(key) }, for: .touchDown)
        button.addAction(UIAction { [weak self] _ in self?.release() },
                         for: [.touchUpInside, .touchUpOutside, .touchCancel])
        return button
    }

    /// Like a real key: at once when it goes down, and again while it is held. Escape and Tab do not repeat.
    private func press(_ key: Typing.Key) {
        UIDevice.current.playInputClick()
        onKey(key)
        release()
        guard key != .escape, key != .tab else { return }
        let timer = Timer(fire: Date(timeIntervalSinceNow: 0.4), interval: 0.08, repeats: true) { [weak self] _ in
            self?.onKey(key)
        }
        RunLoop.main.add(timer, forMode: .common)
        repeating = timer
    }

    private func release() {
        repeating?.invalidate()
        repeating = nil
    }

    /// The keyboard went away under the finger.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { release() }
    }
}
