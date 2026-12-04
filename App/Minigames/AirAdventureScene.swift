import UIKit

/// Native Air Adventure minigame ported from 2.2.3 GML
/// `oMinigame_AirAdventure_Create_0.gml` / `Draw_0.gml`.
/// Semantics: BB flies through scrolling cloud gaps; tap/primary to flap upward,
/// gravity pulls down; passing wall pairs scores +1 token * multiplier; every 10
/// score increases multiplier and plays boost; collision/out-of-bounds kills and
/// resets after 120 frames. Pause toggles via menu/systemPause.
final class AirAdventureScene: FBScene {
    let title = "Air Adventure"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Wall {
        var xPosition: Double
        var y: Double
        var spawner: Bool
    }

    private var initializeRunFlag = true
    private var paused = false
    private var waitFrames = 1
    private var started = false
    private var passing = false
    private var dead = false
    private var deathFrames = 0
    private var distanceTravelled: Double = 0
    private var bbY: Double = 96
    private var bbSpeed: Double = 0
    private var cloudDistance: Double = 128
    private var cloudSpace: Double = 64
    private var cloudXSpace: Double = 128
    private var score = 0
    private var multiplier = 1
    private var bonusFrames = 0
    private var walls: [Wall] = []

    func update(_ dt: TimeInterval) {}

    func suspend() { paused = true }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
        case .primary, .extra:
            flap()
        case .pointer(_, let phase):
            guard phase == .began else { return }
            flap()
        default:
            break
        }
    }

    private func flap() {
        guard !dead, !paused, waitFrames == 0 else { return }
        bbSpeed = -2.5
        started = true
        FBAudio.shared.playSFX("sfxBitPlace")
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { initializeRun() }

        let texC = UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1)
        let texCLight = UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1)

        // Background placeholder (sAA_Background missing from curated manifest).
        FBRenderer.fill(UIColor(red: 120/255, green: 190/255, blue: 240/255, alpha: 1), rect: r, context: context)
        let bgOffset = CGFloat((distanceTravelled / 2).truncatingRemainder(dividingBy: 160))
        FBRenderer.fill(UIColor(red: 150/255, green: 210/255, blue: 255/255, alpha: 0.35),
                        rect: CGRect(x: r.origin.x - bgOffset * s, y: r.origin.y, width: 160*s, height: 144*s), context: context)
        FBRenderer.fill(UIColor(red: 150/255, green: 210/255, blue: 255/255, alpha: 0.35),
                        rect: CGRect(x: r.origin.x + (160 - bgOffset) * s, y: r.origin.y, width: 160*s, height: 144*s), context: context)

        if started && !dead && !paused {
            stepAlive()
        } else if dead {
            stepDead()
        }

        // Walls (32x96 placeholder for sAA_Wall)
        for w in walls {
            let wx = CGFloat(w.xPosition - distanceTravelled)
            let wy = CGFloat(w.y)
            let rect = CGRect(x: r.origin.x + wx * s, y: r.origin.y + wy * s, width: 32*s, height: 96*s)
            FBRenderer.fill(UIColor(red: 80/255, green: 170/255, blue: 90/255, alpha: 1), rect: rect, context: context)
            FBRenderer.stroke(UIColor(red: 40/255, green: 100/255, blue: 50/255, alpha: 1), rect: rect, width: 1, context: context)
        }

        // BB placeholder (sAA_BB missing from curated manifest).
        let bbColor: UIColor = dead ? .red : (bbSpeed < 0 ? .yellow : .orange)
        let bbRect = CGRect(x: r.origin.x + 4*s, y: r.origin.y + CGFloat(bbY - 8) * s, width: 16*s, height: 16*s)
        FBRenderer.fill(bbColor, rect: bbRect, context: context)
        FBRenderer.text("BB", at: CGPoint(x: bbRect.midX - 6*s, y: bbRect.midY - 4*s), size: 6*s, color: .black, context: context)

        // HUD
        FBRenderer.text("\(score)", at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 2*s), size: 8*s, color: texC, context: context)
        if bonusFrames > 0 {
            FBRenderer.text("MULTIPLIER UP!", at: CGPoint(x: r.origin.x + 158*s, y: r.origin.y + 2*s), size: 6*s, color: texC, align: .right, context: context)
            bonusFrames -= 1
        }
        if paused {
            FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("PAUSED", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 69*s), size: 8*s, color: texCLight, align: .center, context: context)
        }
        if waitFrames > 0 { waitFrames -= 1 }
    }

    private func initializeRun() {
        walls.removeAll()
        walls.append(Wall(xPosition: 0, y: 96, spawner: false))
        bbY = 96
        bbSpeed = 0
        distanceTravelled = 0
        cloudDistance = 128
        cloudSpace = 64
        cloudXSpace = 128
        for _ in 0..<3 { newCloud() }
        started = false
        passing = false
        score = 0
        dead = false
        deathFrames = 0
        multiplier = 1
        bonusFrames = 0
        paused = false
        waitFrames = 1
        initializeRunFlag = false
    }

    private func newCloud() {
        let _ = 160.0
        let minY = Int(cloudSpace + 4)
        let maxY = 136
        let y = Double(Int.random(in: min(minY, maxY)...max(minY, maxY)))
        walls.append(Wall(xPosition: cloudDistance, y: y, spawner: true))
        walls.append(Wall(xPosition: cloudDistance, y: y - (cloudSpace + 96), spawner: false))
        cloudDistance += ceil(cloudXSpace)
        cloudSpace = max(cloudSpace - 0.5, 48)
        if cloudSpace == 48 {
            cloudXSpace = max(cloudXSpace - 0.5, 72)
        }
    }

    private func bbRect() -> CGRect {
        CGRect(x: 4, y: bbY - 8, width: 16, height: 16)
    }

    private func wallRect(_ w: Wall) -> CGRect {
        CGRect(x: w.xPosition - distanceTravelled, y: w.y, width: 32, height: 96)
    }

    private func stepAlive() {
        // GML: y += BBSpeed; image_index from BBSpeed; collision/passing checks;
        // then DistanceTravelled += 1; BBSpeed += 0.15.
        bbY += bbSpeed
        let bb = bbRect()
        let hitWall = bbY > 160 || bbY < 0 || walls.contains { bb.intersects(wallRect($0)) }
        let passingNow = walls.contains { bb.intersects(wallRect($0)) }
        if hitWall {
            FBAudio.shared.playSFX("sfxBitExplosion")
            dead = true
            bbSpeed = -3
            return
        }
        if passingNow {
            passing = true
        } else if passing {
            passing = false
            score += 1
            let state = FBGameState.shared
            state.tokens += multiplier
            state.addTokensPerMinigame(id: 1, amount: multiplier)
            if score % 10 == 0 {
                FBAudio.shared.playSFX("sfxBitBoost")
                bonusFrames = 120
                multiplier += 1
            }
            if score > state.hiScores[1] { state.setRunHiScore(id: 1, value: score) }
            let overall = state.records.hiScoresOverall.count > 1 ? state.records.hiScoresOverall[1] : 0
            if score > overall { state.setOverallHiScore(id: 1, value: score) }
            // score == 30 -> get_trophy(2) (trophy system not ported)
        }
        distanceTravelled += 1
        bbSpeed += 0.15
        cleanupWalls()
    }

    private func stepDead() {
        bbSpeed += 0.1
        deathFrames += 1
        bbY += bbSpeed
        if deathFrames >= 120 { initializeRunFlag = true }
    }

    private func cleanupWalls() {
        var i = 0
        while i < walls.count {
            let wx = walls[i].xPosition - distanceTravelled
            if wx <= -32 {
                let wasSpawner = walls[i].spawner
                walls.remove(at: i)
                if wasSpawner { newCloud() }
                continue
            }
            i += 1
        }
    }
}
