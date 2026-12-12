import UIKit

/// Native game-over screen. The GameMaker room owns a jumpscare/death screen;
/// this scene keeps the retry/menu transition without depending on room assets.
final class FBGameOverScene: FBScene {
    let title = "Game Over"
    var viewport: CGRect = .zero

    var onRetry: (() -> Void)?
    var onMenu: (() -> Void)?

    private let surface = CGSize(width: 320, height: 180)
    private var selection = 0
    private let entries = ["Retry Night", "Quit to Menu"]
    private var frame = 0

    private var isEndless: Bool {
        if case .mode(let text) = FBGameState.shared.night { return text == "Endless" }
        return false
    }

    func update(_ dt: TimeInterval) {
        frame += 1
        // `oGameOver_Draw_0`, Endless `Frame == 40`: `audio_play_sound(sfxBitExplosion,50,false,0.75);`.
        if frame == 40 && isEndless {
            FBAudio.shared.playSFX("sfxBitExplosion", volume: 0.75)
        }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        if selection >= entries.count { selection = entries.count - 1 }

        switch action {
        case .up:
            selection = (selection - 1 + entries.count) % entries.count
            FBAudio.shared.playSFX("sfxCamSwitch")
        case .down:
            selection = (selection + 1) % entries.count
            FBAudio.shared.playSFX("sfxCamSwitch")
        case .primary, .extra:
            FBAudio.shared.playSFX("sfxClick")
            activate(entries[selection])
        case .pointer(let rawPoint, let phase):
            guard phase == .began else { return }
            let point = FBRenderer.logicalPoint(rawPoint, logical: surface, in: viewport)
            let row = Int((point.y - 96) / 20)
            if row >= 0 && row < entries.count {
                selection = row
                FBAudio.shared.playSFX("sfxClick")
                activate(entries[row])
            }
        default:
            break
        }
    }

    private func activate(_ option: String) {
        switch option {
        case "Retry Night":
            onRetry?()
        case "Quit to Menu":
            onMenu?()
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let frame = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = frame.width / surface.width
        FBRenderer.fill(UIColor.black, rect: frame, context: context)
        FBRenderer.text("GAME OVER", at: CGPoint(x: frame.origin.x + 96 * scale, y: frame.origin.y + 52 * scale),
                        size: 24 * scale, color: UIColor(red: 0.9, green: 0.2, blue: 0.15, alpha: 1), context: context)
        FBRenderer.text("Use Retry Night to attempt the same night again.",
                        at: CGPoint(x: frame.origin.x + 44 * scale, y: frame.origin.y + 82 * scale),
                        size: 10 * scale, color: UIColor(white: 0.7, alpha: 1), context: context)

        for (index, entry) in entries.enumerated() {
            let y = frame.origin.y + CGFloat(96 + index * 20) * scale
            let color: UIColor = index == selection
                ? UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)
                : UIColor(white: 0.78, alpha: 1)
            FBRenderer.text(entry, at: CGPoint(x: frame.origin.x + 104 * scale, y: y),
                            size: 14 * scale, color: color, context: context)
        }
    }
}
