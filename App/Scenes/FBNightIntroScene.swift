import UIKit

/// Brief native transition into a night. GameMaker uses a room/object sequence;
/// this scene preserves the hand-off point without requiring the blocked room
/// background export.
final class FBNightIntroScene: FBScene {
    let title = "Night Intro"
    var viewport: CGRect = .zero

    var onComplete: (() -> Void)?

    private let surface = CGSize(width: 320, height: 180)
    private let state = FBGameState.shared
    private let night: FBNight
    private var timer: Double = 0
    private let duration: Double = 2.0
    private var finished = false

    init(night: FBNight) {
        self.night = night
    }

    func update(_ dt: TimeInterval) {
        guard !finished else { return }
        timer += dt
        if timer >= duration {
            finished = true
            onComplete?()
        }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .primary, .extra, .pointer:
            guard !finished else { return }
            finished = true
            onComplete?()
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let frame = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = frame.width / surface.width
        FBRenderer.fill(UIColor.black, rect: frame, context: context)

        let nightText: String
        switch night {
        case .number(let value): nightText = "NIGHT \(value)"
        case .mode(let text): nightText = text.uppercased()
        }
        FBRenderer.text(nightText, at: CGPoint(x: frame.origin.x + 88 * scale, y: frame.origin.y + 52 * scale),
                        size: 24 * scale, color: UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 1), context: context)
        FBRenderer.text("Survive until 6 AM", at: CGPoint(x: frame.origin.x + 92 * scale, y: frame.origin.y + 92 * scale),
                        size: 12 * scale, color: .white, context: context)
        FBRenderer.text("Difficulty \(state.difficulty)", at: CGPoint(x: frame.origin.x + 118 * scale, y: frame.origin.y + 116 * scale),
                        size: 10 * scale, color: UIColor(white: 0.7, alpha: 1), context: context)
    }
}
