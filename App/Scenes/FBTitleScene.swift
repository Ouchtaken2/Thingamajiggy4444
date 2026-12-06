import UIKit

/// Native title/front-end flow. This is intentionally a small native menu rather
/// than a copy of the GameMaker title room; it drives the story-night state and
/// hands off to the night intro, office and minigame slices.
final class FBTitleScene: FBScene {
    let title = "Frickbear's 3"
    var viewport: CGRect = .zero

    var onNewGame: (() -> Void)?
    var onContinue: (() -> Void)?
    var onMinigames: (() -> Void)?
    var onCustomNight: (() -> Void)?
    var onEndlessNight: (() -> Void)?

    private let surface = CGSize(width: 320, height: 180)
    private let state = FBGameState.shared
    private var selection = 0

    private var entries: [String] {
        var result = ["New Game"]
        if state.canContinue { result.append("Continue") }
        result.append("Minigames")
        result.append("Custom Night")
        result.append("Endless Night")
        result.append("Quit")
        return result
    }

    func update(_ dt: TimeInterval) {}

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        let options = entries
        guard !options.isEmpty else { return }
        if selection >= options.count { selection = options.count - 1 }

        switch action {
        case .up:
            selection = (selection - 1 + options.count) % options.count
            FBAudio.shared.playSFX("sfxCamSwitch")
        case .down:
            selection = (selection + 1) % options.count
            FBAudio.shared.playSFX("sfxCamSwitch")
        case .primary, .extra:
            FBAudio.shared.playSFX("sfxClick")
            activate(options[selection])
        case .pointer(let rawPoint, let phase):
            guard phase == .began else { return }
            let point = FBRenderer.logicalPoint(rawPoint, logical: surface, in: viewport)
            let row = Int((point.y - 56) / 20)
            if row >= 0 && row < options.count {
                selection = row
                FBAudio.shared.playSFX("sfxClick")
                activate(options[row])
            }
        case .menu, .secondary, .systemPause:
            break
        default:
            break
        }
    }

    private func activate(_ option: String) {
        switch option {
        case "New Game":
            onNewGame?()
        case "Continue":
            onContinue?()
        case "Minigames":
            onMinigames?()
        case "Custom Night":
            onCustomNight?()
        case "Endless Night":
            onEndlessNight?()
        case "Quit":
            break
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let frame = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = frame.width / surface.width
        FBRenderer.fill(UIColor.black, rect: frame, context: context)
        FBRenderer.text("FRICKBEAR'S 3", at: CGPoint(x: frame.origin.x + 22 * scale, y: frame.origin.y + 18 * scale),
                        size: 26 * scale, color: UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 1), context: context)
        FBRenderer.text("NATIVE 2.2.2", at: CGPoint(x: frame.origin.x + 110 * scale, y: frame.origin.y + 44 * scale),
                        size: 11 * scale, color: .white, context: context)

        let options = entries
        for (index, entry) in options.enumerated() {
            let y = frame.origin.y + CGFloat(56 + index * 20) * scale
            let color: UIColor = index == selection
                ? UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)
                : UIColor(white: 0.78, alpha: 1)
            FBRenderer.text(entry, at: CGPoint(x: frame.origin.x + 40 * scale, y: y),
                            size: 14 * scale, color: color, context: context)
        }
        FBRenderer.text("D-pad select  •  A confirm", at: CGPoint(x: frame.origin.x + 62 * scale, y: frame.maxY - 20 * scale),
                        size: 9 * scale, color: UIColor(white: 0.5, alpha: 1), context: context)
    }
}
