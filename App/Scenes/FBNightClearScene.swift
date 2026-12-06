import UIKit

/// Native night-clear screen. It advances or ends the story run; the GameMaker
/// version is a room with a results object, but the state transition is the
/// part the port needs.
final class FBNightClearScene: FBScene {
    let title = "Night Clear"
    var viewport: CGRect = .zero

    var onNext: (() -> Void)?
    var onMenu: (() -> Void)?

    private let surface = CGSize(width: 320, height: 180)
    private let state = FBGameState.shared
    private let finalNight: Bool
    private var selection = 0

    init(finalNight: Bool) {
        self.finalNight = finalNight
    }

    private var entries: [String] {
        finalNight ? ["Main Menu"] : ["Next Night", "Main Menu"]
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
            let row = Int((point.y - 96) / 20)
            if row >= 0 && row < options.count {
                selection = row
                FBAudio.shared.playSFX("sfxClick")
                activate(options[row])
            }
        default:
            break
        }
    }

    private func activate(_ option: String) {
        switch option {
        case "Next Night":
            onNext?()
        case "Main Menu":
            onMenu?()
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let frame = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = frame.width / surface.width
        FBRenderer.fill(UIColor.black, rect: frame, context: context)

        let heading = finalNight ? "NIGHT COMPLETE" : "6 AM - SURVIVED"
        FBRenderer.text(heading, at: CGPoint(x: frame.origin.x + 74 * scale, y: frame.origin.y + 46 * scale),
                        size: 20 * scale, color: UIColor(red: 0.4, green: 0.9, blue: 0.5, alpha: 1), context: context)
        let nightText: String
        switch state.night {
        case .number(let value): nightText = "Night \(value)"
        case .mode(let text): nightText = text
        }
        FBRenderer.text(nightText, at: CGPoint(x: frame.origin.x + 126 * scale, y: frame.origin.y + 74 * scale),
                        size: 12 * scale, color: .white, context: context)
        FBRenderer.text("Tokens: \(state.tokens)", at: CGPoint(x: frame.origin.x + 122 * scale, y: frame.origin.y + 92 * scale),
                        size: 11 * scale, color: UIColor(white: 0.75, alpha: 1), context: context)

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
