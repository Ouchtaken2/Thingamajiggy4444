import UIKit

/// On-screen controls. Buttons emit `FBAction` values instead of synthesising
/// keyboard events, so every scene receives the same logical input.
final class TouchOverlayView: UIView {

    var onAction: ((FBAction) -> Void)?
    private let buttonSize: CGFloat = 46

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = true
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        subviews.forEach { $0.removeFromSuperview() }

        let pad = CGRect(x: bounds.minX + 14, y: bounds.maxY - 14 - buttonSize * 3,
                         width: buttonSize * 3, height: buttonSize * 3)
        addButton("▲", frame: CGRect(x: pad.midX - buttonSize / 2, y: pad.minY,
                                     width: buttonSize, height: buttonSize), action: .up)
        addButton("◀", frame: CGRect(x: pad.minX, y: pad.midY - buttonSize / 2,
                                     width: buttonSize, height: buttonSize), action: .left)
        addButton("▶", frame: CGRect(x: pad.maxX - buttonSize, y: pad.midY - buttonSize / 2,
                                     width: buttonSize, height: buttonSize), action: .right)
        addButton("▼", frame: CGRect(x: pad.midX - buttonSize / 2, y: pad.maxY - buttonSize,
                                     width: buttonSize, height: buttonSize), action: .down)

        let baseY = bounds.maxY - 70
        addButton("A", frame: CGRect(x: bounds.maxX - 150, y: baseY,
                                     width: buttonSize, height: buttonSize), action: .primary)
        addButton("B", frame: CGRect(x: bounds.maxX - 96, y: baseY,
                                     width: buttonSize, height: buttonSize), action: .secondary)
        addButton("⚙", frame: CGRect(x: bounds.maxX - 56, y: bounds.minY + 14,
                                     width: buttonSize, height: buttonSize), action: .menu)
    }

    private func addButton(_ label: String, frame: CGRect, action: FBAction) {
        let button = UIButton(type: .custom)
        button.frame = frame
        button.setTitle(label, for: .normal)
        button.titleLabel?.font = UIFont.boldSystemFont(ofSize: 20)
        button.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        button.layer.cornerRadius = buttonSize / 2
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.white.withAlphaComponent(0.45).cgColor
        button.tag = tag(for: action)
        button.addTarget(self, action: #selector(pressed(_:)), for: .touchUpInside)
        addSubview(button)
    }

    private func tag(for action: FBAction) -> Int {
        switch action {
        case .up: return 1
        case .down: return 2
        case .left: return 3
        case .right: return 4
        case .primary: return 5
        case .secondary: return 6
        case .menu: return 7
        default: return 0
        }
    }

    @objc private func pressed(_ sender: UIButton) {
        let actions: [Int: FBAction] = [
            1: .up, 2: .down, 3: .left, 4: .right,
            5: .primary, 6: .secondary, 7: .menu
        ]
        if let action = actions[sender.tag] { onAction?(action) }
    }
}
