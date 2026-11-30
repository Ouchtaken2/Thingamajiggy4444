import UIKit

/// Minimal native Cupcake Clicker. The recovered GML drives a sprite swap and
/// a counter; this slice keeps the same interaction while real assets are
/// ingested from the 2.2.2 dump.
final class CupcakeClickerScene: FBScene {
    let title = "Cupcake Clicker"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)
    private var count = 0
    private var frame = 0
    private var frameTime: TimeInterval = 0

    func update(_ dt: TimeInterval) {
        frameTime += dt
        if frameTime >= 0.12 {
            frameTime = 0
            frame = (frame + 1) % 4
        }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .primary, .extra:
            count += 1
            frame = (frame + 1) % 4
        case .pointer(let point, let phase):
            guard phase == .began else { return }
            count += 1
            frame = (frame + 1) % 4
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let rect = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = rect.width / surface.width
        FBRenderer.fill(UIColor(red: 0.12, green: 0.1, blue: 0.22, alpha: 1), rect: rect, context: context)
        let cupcake = CGRect(
            x: rect.midX - 32 * scale,
            y: rect.midY - 32 * scale,
            width: 64 * scale,
            height: 64 * scale
        )
        FBRenderer.draw(FBAssets.shared.frame(set: "cupcake", index: frame), in: cupcake, context: context)
        FBRenderer.text("CUPCAKES: \(count)", at: CGPoint(x: rect.origin.x + 12 * scale, y: rect.origin.y + 10 * scale),
                        size: 12 * scale, color: .white, context: context)
    }
}
