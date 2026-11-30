import UIKit

/// Music Maniac: six-frame music-man loop with falling notes. The sprite sets
/// and `mus_Carnie` track come from the ingested 2.2.2 assets.
final class MusicManiacScene: FBScene {
    let title = "Music Maniac"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 640, height: 360)
    private var frame = 0
    private var notes: [CGFloat] = [0.2, 0.5, 0.8]
    private var elapsed: TimeInterval = 0

    func update(_ dt: TimeInterval) {
        elapsed += dt
        frame = Int(elapsed / 0.15) % 6
        notes = notes.map { $0 + CGFloat(dt) * 0.35 }
        if notes.count < 5, elapsed.truncatingRemainder(dividingBy: 0.7) < dt {
            notes.append(0)
        }
        notes.removeAll { $0 > 1 }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        if case .primary = action {
            notes.removeFirst()
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let rect = FBRenderer.fitRect(logical: surface, in: bounds)
        let sx = rect.width / surface.width
        let sy = rect.height / surface.height
        FBRenderer.draw(FBAssets.shared.frame(set: "musicMan", index: frame), in: rect, context: context)

        for progress in notes {
            let x = rect.origin.x + rect.width * 0.7
            let y = rect.origin.y + CGFloat(progress) * rect.height
            FBRenderer.draw(
                FBAssets.shared.frame(set: "note", index: 0),
                in: CGRect(x: x, y: y, width: 28 * sx, height: 28 * sy),
                context: context
            )
        }
    }
}
