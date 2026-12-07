import UIKit

/// Native Chomping With Chica ported from 2.2.3 GML
/// `oMinigame_ChicasFeedingFrenzy_Create_0.gml` / `Draw_0.gml`.
/// Semantics: hold to open mouth, eat pizzas, avoid bombs, combo tokens, speed ramps.
final class ChicasFeedingFrenzyScene: FBScene {
    let title = "Chomping With Chica"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Projectile {
        var isBomb: Bool
        var arcHeight: Double
        var speed: Double
        var xPosition: Double
    }

    private var initialized = false
    private var paused = true
    private var frame: Double = 0
    private var spawnTimer: Double = 0
    private var projectiles: [Projectile] = []
    private var speed: Double = 1
    private var score = 0
    private var combo = 0
    private var dead = false
    private var projNum = 0
    private var eatAnim: Double = 0
    private var killShake: Double = 0
    private var bombOrd: [Int] = [0, 0, 0, 0, 1]
    private var deathFrames: Double = 0
    private var botClick = false
    private var activateBot = false
    private var mouseHeld = false
    private var pointerDown = false

    func update(_ dt: TimeInterval) {
        if !initialized { initializeRun() }
    }
    func suspend() { paused = true; pointerDown = false; mouseHeld = false }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .primary, .secondary, .extra, .left, .right, .up, .down:
            if paused { paused = false } else { mouseHeld.toggle() }
        case .menu, .systemPause:
            paused.toggle()
            if paused { mouseHeld = false; pointerDown = false }
        case .pointer(_, let phase):
            if phase == .began {
                pointerDown = true
                if paused { paused = false } else { mouseHeld = true }
            }
            if phase == .ended || phase == .cancelled { pointerDown = false; mouseHeld = false }
            if phase == .moved { if pointerDown && !paused { mouseHeld = true } }
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if !initialized { initializeRun() }

        let texC = UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1)
        let texCLight = UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1)

        let mouthOpen = (mouseHeld || botClick) && !paused
        var chicaSprite = Int(floor(frame * 2)) % 2
        if mouthOpen { chicaSprite = 2 + Int(ceil(eatAnim)) }
        if dead { chicaSprite = 4 }

        FBRenderer.draw(FBAssets.shared.frame(set: "sCFF_Background", index: 0), in: r, context: context)

        // Shadows
        for p in projectiles {
            let y = arcY(p.xPosition, p.arcHeight) + 4
            let img = FBAssets.shared.frame(set: "sCFF_Projectiles", index: (p.isBomb ? 1 : 0) + 2)
            FBRenderer.draw(img, in: CGRect(x: r.origin.x + CGFloat(p.xPosition + 4)*s, y: r.origin.y + CGFloat(y)*s, width: 16*s, height: 16*s), context: context)
        }
        FBRenderer.draw(FBAssets.shared.frame(set: "sCFF_Chica", index: chicaSprite), in: CGRect(x: r.origin.x + CGFloat(96 + killShake)*s, y: r.origin.y + 48*s, width: 64*s, height: 64*s), context: context)
        if Int(frame * 60) % 2 == 1 { killShake *= -0.95 }

        // Projectiles
        for p in projectiles {
            let y = arcY(p.xPosition, p.arcHeight)
            let img = FBAssets.shared.frame(set: "sCFF_Projectiles", index: p.isBomb ? 1 : 0)
            FBRenderer.draw(img, in: CGRect(x: r.origin.x + CGFloat(p.xPosition)*s, y: r.origin.y + CGFloat(y)*s, width: 16*s, height: 16*s), context: context)
        }

        FBRenderer.text("Score:\(score)", at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 2*s), size: 8*s, color: texC, context: context)
        FBRenderer.text("Combo:\(combo)", at: CGPoint(x: r.origin.x + 158*s, y: r.origin.y + 2*s), size: 8*s, color: texC, align: .right, context: context)

        let state = FBGameState.shared
        if score > state.hiScores[2] { state.setRunHiScore(id: 2, value: score) }
        let overall = state.records.hiScoresOverall.count > 2 ? state.records.hiScoresOverall[2] : 0
        if score > overall { state.setOverallHiScore(id: 2, value: score) }

        if dead { deathFrames += 1.0 / 60.0 }
        if deathFrames > 3 { initializeRun(); return }

        if paused {
            FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("PAUSED", at: CGPoint(x: r.midX, y: r.origin.y + 69*s), size: 8*s, color: texCLight, align: .center, context: context)
            return
        }

        var effectiveMouthOpen = mouthOpen
        if activateBot { botClick = true; effectiveMouthOpen = true }

        // Projectile logic (GML mutates array while iterating)
        var i = 0
        while i < projectiles.count {
            var p = projectiles[i]
            let y = arcY(p.xPosition, p.arcHeight)
            if y >= 128 {
                if !p.isBomb { combo = 0 }
                projectiles.remove(at: i)
                continue
            }
            if abs(p.xPosition - 112) < 4 && p.isBomb && activateBot {
                botClick = false; effectiveMouthOpen = false
            }
            if abs(p.xPosition - 112) < 4 && effectiveMouthOpen {
                if p.isBomb {
                    dead = true
                    projectiles.removeAll()
                    killShake = 4
                    FBAudio.shared.playSFX("sfxBitExplosion")
                    break
                }
                projectiles.remove(at: i)
                score += 1
                combo += 1
                eatAnim = 1
                FBAudio.shared.playSFX("sfxBitCrunch")
                if combo % 5 == 0 {
                    let tokensEarned = min(Int(ceil(Double(combo) / 50.0)), 10)
                    state.tokens += tokensEarned
                    state.addTokensPerMinigame(id: 2, amount: tokensEarned)
                }
                if score % 50 == 0 && bombOrd.count > 2 {
                    if bombOrd[0] == 1 { bombOrd.remove(at: 1) } else { bombOrd.remove(at: 0) }
                }
                continue
            }
            p.xPosition += p.speed
            projectiles[i] = p
            i += 1
        }

        if spawnTimer >= (30.0 / speed) && !dead {
            if projNum % max(1, bombOrd.count) == 0 { bombOrd.shuffle() }
            let isBomb = bombOrd[projNum % max(1, bombOrd.count)] == 1
            projectiles.append(Projectile(isBomb: isBomb, arcHeight: Double(Int.random(in: 40...100)), speed: speed, xPosition: 0))
            projNum += 1
            spawnTimer = Double(Int.random(in: 0...max(0, Int(round(10.0 / speed)))))
        }

        frame += 1.0 / 60.0
        spawnTimer += 1
        eatAnim = max(eatAnim - 0.2, 0) * (effectiveMouthOpen ? 1 : 0)
        speed = 1 + (Double(score) / 100.0)
    }

    private func initializeRun() {
        initialized = true
        paused = true
        frame = 0
        spawnTimer = 0
        projectiles = []
        speed = 1
        score = 0
        combo = 0
        dead = false
        projNum = 0
        eatAnim = 0
        killShake = 0
        bombOrd = [0, 0, 0, 0, 1]
        deathFrames = 0
        botClick = false
        activateBot = false
        mouseHeld = false
    }

    private func arcY(_ x: Double, _ arcHeight: Double) -> Double {
        // GML arc_y: ((arg0 * (arg0 - 112)) / arg1) + 80
        return ((x * (x - 112)) / arcHeight) + 80
    }
}
