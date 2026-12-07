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
    private var cupcakeYSpeed: CGFloat = 0

    // Asset set name — curated by ingest-umt.ps1; falls back to placeholder.
    private let cupcakeSet = "cupcake"

    func update(_ dt: TimeInterval) {
        frameTime += dt
        // advance at ~30 fps (matches GML frame pacing for this minigame)
        if frameTime >= (1.0 / 30.0) {
            frameTime = 0
            frame = (frame + 1) % 4
            animFrame += 1

            if animFrame > blinkFrame {
                let blink = (animFrame - blinkFrame) / 5
                if blink >= 4 {
                    blinkFrame += Int.random(in: 60...240)
                }
            }
            shake -= (shake / 10)
            if shake < 0.1 { shake = 0 }

            // 2.2.3 oMinigame_CupcakeClicker_Draw_0: burst animation when meter full.
            if cupcakeMeter >= 1.0 {
                cupcakeAngle += 15
                cupcakeSize -= (cupcakeSize / 10)
                cupcakeYSpeed += 0.3
                cupcakeY += cupcakeYSpeed
                if cupcakeY > 220 {
                    // reset after cupcake exits screen
                    cupcakeMeter = 0
                    cupcakeY = 72
                    cupcakeYSpeed = 0
                    cupcakeSize = 1.0
                    cupcakeAngle = 0
                }
            }
        }
    }

    func suspend() {}

    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .primary, .extra:
            guard cupcakeMeter < 1.0 else { return }
            score += 1
            cupcakeMeter += 1.0 / 30.0
            shake = 5
            // 2.2.3 oMinigame_CupcakeClicker_Draw_0: click/crunch cue.
            FBAudio.shared.playSFX("sfxBitCrunch")

            // every 5 clicks grant 1 token
            if score % 5 == 0 {
                let state = FBGameState.shared
                state.tokens += 1
                state.addTokensPerMinigame(id: 9, amount: 1)
            }

            // update high scores (mirrors GML, minigame id 9)
            let state = FBGameState.shared
            if score > state.hiScores[9] { state.setRunHiScore(id: 9, value: score) }
            let overall = state.records.hiScoresOverall.count > 9 ? state.records.hiScoresOverall[9] : 0
            if score > overall { state.setOverallHiScore(id: 9, value: score) }

            // when meter fills, start burst (GML keeps CupcakeMeter >= 1)
            if cupcakeMeter >= 1.0 {
                cupcakeY = 72
                cupcakeYSpeed = -6
                cupcakeSize = 1.0
                cupcakeAngle = 0
                // 2.2.3 oMinigame_CupcakeClicker_Draw_0: burst on meter fill.
                FBAudio.shared.playSFX("sfxBitExplosion")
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