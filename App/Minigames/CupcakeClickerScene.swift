import UIKit

/// Native Cupcake Clicker minigame ported from GML `oMinigame_CupcakeClicker`.
/// GML logic distilled:
/// - Score increments on click; every 5 clicks grants 1 token.
/// - CupcakeMeter fills at 1/30 per click; when >= 1 the cupcake rises,
///   a trophy plays, and the meter resets.
/// - High scores stored in global.HiScores[9] and global.HiScoresOverall[9].
final class CupcakeClickerScene: FBScene {
    let title = "Cupcake Clicker"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)
    private var score = 0
    private var cupcakeMeter = 0.0
    private var frame = 0
    private var frameTime: TimeInterval = 0

    // GML-approximated animation state
    private var blinkFrame: Int = 0
    private var animFrame: Int = 0
    private var shake: CGFloat = 0
    private var cupcakeY: CGFloat = 72
    private var cupcakeSize: CGFloat = 1.0
    private var cupcakeAngle: CGFloat = 0

    // Asset set name — curated by ingest-umt.ps1; falls back to placeholder.
    private let cupcakeSet = "cupcake"

    func update(_ dt: TimeInterval) {
        frameTime += dt
        if frameTime >= (1.0 / 30.0) {
            frameTime = 0
            frame = (frame + 1) % 4
            animFrame += 1

            // blink logic from GML: BlinkFrame timer, alternate frames
            if animFrame > blinkFrame {
                let blink = (animFrame - blinkFrame) / 5
                let bonFrame = 2 - abs((blink % 4) - 2)
                if blink >= 4 {
                    blinkFrame += 60  // irandom_range(60, 240) approximated
                }
                shake = max(0, shake - (shake / 10))
                if shake > 0 || cupcakeMeter >= 1 {
                    // force "bonked" frame when shaking or meter full
                }
            }

            // meter drain / decay approximation
            // GML doesn't explicitly drain meter except via the >= 1 check;
            // we keep it persistent until reset by a trophy.
        }
    }

    func suspend() {}

    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .primary, .extra:
            // left-click or primary fire → click cupcake
            score += 1
            cupcakeMeter += 1.0 / 30.0
            // 2.2.3 oMinigame_CupcakeClicker_Draw_0: click/crunch cue.
            FBAudio.shared.playSFX("sfxBitCrunch")

            // every 5 clicks grant 1 token
            if score % 5 == 0 {
                addTokens(1)
            }

            // update high scores (mirrors GML)
            if score > HiScore(for: .cupcakeClicker) {
                setHiScore(.cupcakeClicker, score)
            }
            if score > HiScoreOverall(for: .cupcakeClicker) {
                setHiScoreOverall(.cupcakeClicker, score)
            }

            // when meter fills, rise cupcake and award trophy
            if cupcakeMeter >= 1.0 {
                cupcakeMeter = 0
                cupcakeY = -6  // initial rise speed via CupcakeYSpeed ≈ -6
                cupcakeSize = 0  // start small (GML: CupcakeSize = 0 when meter >= 1)
                cupcakeAngle += 15
                // 2.2.3 oMinigame_CupcakeClicker_Draw_0: burst on meter fill.
                FBAudio.shared.playSFX("sfxBitExplosion")
            } else {
                // otherwise shake briefly
                shake = 5
            }
        case .pointer(_, let phase):
            guard phase == .began else { return }
            // pointer click also counts as a click (same as primary)
            self.perform(.primary)
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let surfaceRect = FBRenderer.fitRect(logical: surface, in: bounds)

        // Draw minigame surface (black background with score text)
        // In the real GML this draws to a surface; we draw the live state instead.
        FBRenderer.fill(UIColor(red: 0, green: 0, blue: 0, alpha: 1), rect: surfaceRect, context: context)

        // Draw score at top-left
        FBRenderer.text(
            "SCORE: \(score)",
            at: CGPoint(x: surfaceRect.origin.x + 4, y: surfaceRect.origin.y + 4),
            size: 10, color: .white, context: context
        )

        // Draw cupcake meter bar at bottom (GML: draw_rectangle_color(0, 140, global.CupcakeMeter * 160, 144))
        let meterWidth = max(0, min(160, cupcakeMeter * 160))
        FBRenderer.fill(
            UIColor(red: 1, green: 0.8, blue: 0, alpha: 1),
            rect: CGRect(x: surfaceRect.origin.x, y: surfaceRect.origin.y + 140, width: meterWidth, height: 4),
            context: context
        )

        // Draw cupcake sprite
        let cupRect = CGRect(
            x: surfaceRect.midX - 32 * cupcakeSize,
            y: cupcakeY - 32 * cupcakeSize,
            width: 64 * cupcakeSize,
            height: 64 * cupcakeSize
        )
        FBRenderer.draw(
            FBAssets.shared.frame(set: cupcakeSet, index: frame),
            in: cupRect,
            context: context
        )

        // When meter is full, draw the "rising / animated" cupcake
        if cupcakeMeter >= 1.0 {
            // cupcake already drawn above with size/angle changes;
            // additionally render a simple "trophy" indicator
            FBRenderer.text(
                "TOAST!",
                at: CGPoint(x: surfaceRect.midX, y: surfaceRect.origin.y + 8),
                size: 10, color: .yellow, context: context
            )
        }
    }

    // MARK: High score helpers (mirror global.HiScores[9] / [9] overall)

    private var hiScores: [Int: Int] {
        // In a full port these would read/write the shared game state.
        // For now return defaults so UI can display something.
        return [:]
    }

    private func HiScore(for id: FBMinigameID) -> Int {
        // placeholder read — would pull from FBGameState.shared.hiScores[id.rawValue]
        return 0
    }

    private func setHiScore(_ id: FBMinigameID, _ value: Int) {
        // placeholder write
    }

    private var hiScoresOverall: [Int: Int] {
        return [:]
    }

    private func HiScoreOverall(for id: FBMinigameID) -> Int {
        return 0
    }

    private func setHiScoreOverall(_ id: FBMinigameID, _ value: Int) {
        // placeholder write
    }

    private func addTokens(_ count: Int) {
        // would increment FBGameState.shared.tokens
    }
}