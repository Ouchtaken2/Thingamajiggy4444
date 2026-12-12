import UIKit

/// Native front end. No WebKit: every entry point is a native scene.
final class FBIntroScene: FBScene {
    let title = "Frickbear's 3"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 320, height: 180)
    private var selection = 0
    private let entries = [
        "Freddy Fazsweep",
        "Golden Fazsweep",
        "Cupcake Clicker",
        "Music Maniac",
        "Hare Pairs",
        "Scott's Slots",
        "Chomping With Chica",
        "Circus Sorter",
        "Air Adventure",
        "Puppet Patrol",
        "Pirate Plunder",
        "Mangle Tangle Mania",
        "Tipsy Tapper",
        "Midnight Motorist",
        "DoofPix",
        "Trash Stacker",
        "Endo Chase"
    ]
    var onSelect: ((Int) -> Void)?

    func update(_ dt: TimeInterval) {}

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .up:
            selection = (selection - 1 + entries.count) % entries.count
            FBAudio.shared.playSFX("sfxCamSwitch")
        case .down:
            selection = (selection + 1) % entries.count
            FBAudio.shared.playSFX("sfxCamSwitch")
        case .primary, .extra:
            FBAudio.shared.playSFX("sfxClick")
            onSelect?(selection)
        case .pointer(let rawPoint, let phase):
            guard phase == .began else { return }
            let point = FBRenderer.logicalPoint(rawPoint, logical: surface, in: viewport)
            let row = Int((point.y - 56) / 20)
            if row >= 0 && row < entries.count {
                selection = row
                FBAudio.shared.playSFX("sfxClick")
                onSelect?(row)
            }
        case .left, .right, .secondary, .menu, .systemPause:
            // `oExtras_Minigames`: `sfxBump` for scroll/menu extras; `sfxCamSwitch` + `sfxClick` above.
            FBAudio.shared.playSFX("sfxBump")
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

        for (index, entry) in entries.enumerated() {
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
