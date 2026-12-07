import UIKit

/// Native Circus Sorter ported from 2.2.3 GML
/// `oMinigame_CircusSorter_Create_0.gml` / `Draw_0.gml` / `oCS_Bidybab_*`.
/// Semantics: drag Bidybabs to Baby (left) and Minireenas to Ballora (right);
/// timeout or wrong sort causes jumpscare.
final class CircusSorterScene: FBScene {
    let title = "Circus Sorter"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Baby {
        var isBidybab: Bool
        var x: Double
        var y: Double
        var xSpeed: Double
        var ySpeed: Double
        var timer: Int = 480
        var grabbed = false
        var tickdownSpeed: Int = 1
    }

    private var initialized = false
    private var paused = true
    private var score = 0
    private var frame = 0
    private var babiesMade = 0
    private var maxDifficulty = 0
    private var grabbedBaby: Int? = nil
    private var grabX: Double = 0
    private var grabY: Double = 0
    private var spawnTimer = 0
    private var babyHeight: Double = 0
    private var babySpeed: Double = 0
    private var babyHappy = false
    private var balloraHeight: Double = 0
    private var balloraSpeed: Double = 0
    private var balloraHappy = false
    private var dead = false
    private var deathFrames = 0
    private var jumpscareType = false // false=Baby side? matches GML usage
    private var jumpscareOffset: Double = 144
    private var babies: [Baby] = []
    private var pointerDown = false
    private var pointerBegan = false
    private var pointerPos = CGPoint(x: 80, y: 72)

    func update(_ dt: TimeInterval) { if !initialized { initializeRun() } }
    func suspend() { paused = true; pointerDown = false; pointerBegan = false; if let g = grabbedBaby, babies.indices.contains(g) { babies[g].grabbed = false }; grabbedBaby = nil }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
            if paused {
                pointerDown = false; pointerBegan = false
                if let g = grabbedBaby, babies.indices.contains(g) { babies[g].grabbed = false }
                grabbedBaby = nil
            }
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            pointerPos = p
            if phase == .began { pointerDown = true; pointerBegan = true; if paused { paused = false } }
            if phase == .ended || phase == .cancelled { pointerDown = false }
        case .primary, .secondary, .extra, .left, .right, .up, .down:
            if paused { paused = false }
        default: break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if !initialized { initializeRun() }
        let texC = UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1)
        let texCLight = UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1)

        FBRenderer.fill(.black, rect: r, context: context)
        FBRenderer.draw(FBAssets.shared.frame(set: "sCS_Belts", index: (frame / 10) % 3), in: CGRect(x: r.origin.x + 72*s, y: r.origin.y + 8*s, width: 16*s, height: 64*s), context: context)
        FBRenderer.draw(FBAssets.shared.frame(set: "sCS_Belts", index: 3 + ((frame / 10) % 3)), in: CGRect(x: r.origin.x + 72*s, y: r.origin.y + 128*s, width: 16*s, height: 16*s), context: context)
        FBRenderer.draw(FBAssets.shared.frame(set: "sCS_Background", index: 0), in: r, context: context)

        // Babies
        for b in babies {
            let imgSet = b.isBidybab ? "sCS_Bidybab" : "sCS_Minireena"
            let img = FBAssets.shared.frame(set: imgSet, index: (b.timer / 15) % 4)
            FBRenderer.draw(img, in: CGRect(x: r.origin.x + CGFloat(b.x)*s, y: r.origin.y + CGFloat(b.y)*s, width: 16*s, height: 16*s), context: context)
        }

        var babyFrame = (frame / 30) % 2
        var balloraFrame = babyFrame
        if babyHappy { babyFrame = 2 }
        if balloraHappy { balloraFrame = 2 }
        FBRenderer.draw(FBAssets.shared.frame(set: "sCS_BabyBallora", index: babyFrame), in: CGRect(x: r.origin.x + 20*s, y: r.origin.y + CGFloat(80 + babyHeight)*s, width: 32*s, height: 32*s), context: context)
        FBRenderer.draw(FBAssets.shared.frame(set: "sCS_BabyBallora", index: balloraFrame + 3), in: CGRect(x: r.origin.x + 140*s, y: r.origin.y + CGFloat(80 + balloraHeight)*s, width: 32*s, height: 32*s), context: context)
        FBRenderer.text("\(score)", at: CGPoint(x: r.origin.x + 4*s, y: r.origin.y + 4*s), size: 8*s, color: texCLight, context: context)

        let state = FBGameState.shared
        if score > state.hiScores[6] { state.setRunHiScore(id: 6, value: score) }
        let overall = state.records.hiScoresOverall.count > 6 ? state.records.hiScoresOverall[6] : 0
        if score > overall { state.setOverallHiScore(id: 6, value: score) }

        if (babyHeight + babySpeed) >= 0 { babyHeight = 0; babySpeed = -1 * floor(babySpeed * 0.75); if babySpeed == 0 { babyHappy = false } }
        babyHeight += babySpeed; babySpeed += 0.25
        if (balloraHeight + balloraSpeed) >= 0 { balloraHeight = 0; balloraSpeed = -1 * floor(balloraSpeed * 0.75); if balloraSpeed == 0 { balloraHappy = false } }
        balloraHeight += balloraSpeed; balloraSpeed += 0.25

        if dead {
            babies.removeAll()
            deathFrames += 1
            if deathFrames > 180 { initializeRun(); return }
            jumpscareOffset -= jumpscareOffset / 5
            let jumpX = sin(Double(deathFrames) * 90.0 * .pi / 180.0) * Double(2 - deathFrames / 60)
            FBRenderer.draw(FBAssets.shared.frame(set: "sCS_Jumpscare", index: jumpscareType ? 1 : 0), in: CGRect(x: r.origin.x + CGFloat(jumpX)*s, y: r.origin.y + CGFloat(jumpscareOffset)*s, width: 160*s, height: 144*s), context: context)
            return
        }

        if paused {
            FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("PAUSED", at: CGPoint(x: r.midX, y: r.origin.y + 69*s), size: 8*s, color: texCLight, align: .center, context: context)
            return
        }

        doSpawnLogic()
        handleGrab()
        stepBabies(state: state)

        frame += 1
        spawnTimer += 1
    }

    private func initializeRun() {
        initialized = true; paused = true; score = 0; frame = 0; babiesMade = 0; maxDifficulty = 0
        grabbedBaby = nil; grabX = 0; grabY = 0; spawnTimer = 0
        babyHeight = 0; babySpeed = 0; babyHappy = false
        balloraHeight = 0; balloraSpeed = 0; balloraHappy = false
        dead = false; deathFrames = 0; jumpscareType = false; jumpscareOffset = 144
        babies = []; pointerDown = false
    }

    private func spawnBaby(verticalSide: Int, horizontalSide: Int) {
        let isBidybab = Bool.random()
        babies.append(Baby(isBidybab: isBidybab, x: 72, y: Double(68 + verticalSide * 52), xSpeed: Double(horizontalSide) * 0.25, ySpeed: Double(verticalSide) * -0.25))
    }

    private func doSpawnLogic() {
        let verticalSide = ((babiesMade % 2) * 2) - 1
        var horizontalSide = Int.random(in: -1...1)
        switch babiesMade / 8 {
        case 0:
            if spawnTimer % 100 == 0 { spawnBaby(verticalSide: verticalSide, horizontalSide: horizontalSide); babiesMade += 1; spawnTimer = 0 }
        case 1:
            if spawnTimer % 100 == 0 {
                horizontalSide = Bool.random() ? 1 : -1
                spawnBaby(verticalSide: verticalSide, horizontalSide: horizontalSide)
                if verticalSide == -1 { spawnBaby(verticalSide: verticalSide, horizontalSide: -horizontalSide) }
                babiesMade += 1; spawnTimer = 0
            }
        case 2:
            if spawnTimer % 100 == 0 {
                horizontalSide = Bool.random() ? 1 : -1
                spawnBaby(verticalSide: verticalSide, horizontalSide: horizontalSide)
                spawnBaby(verticalSide: verticalSide, horizontalSide: -horizontalSide)
                babiesMade += 1; spawnTimer = 0
            }
        case 3:
            if spawnTimer % 60 == 0 {
                let v2 = (((babiesMade * 2) % 2) * 2) - 1
                spawnBaby(verticalSide: v2, horizontalSide: horizontalSide)
                babiesMade += 1; spawnTimer = 0 // GML used +=0.5 and floor; simplified to 1 for parity of spawn rate feel
            }
        case 4:
            if spawnTimer % 100 == 0 {
                spawnBaby(verticalSide: verticalSide, horizontalSide: horizontalSide)
                horizontalSide = Int.random(in: -1...1)
                spawnBaby(verticalSide: -verticalSide, horizontalSide: horizontalSide)
                babiesMade += 1; spawnTimer = 0
            }
        case 5:
            if spawnTimer % 90 == 0 {
                horizontalSide = Bool.random() ? 1 : -1
                spawnBaby(verticalSide: verticalSide, horizontalSide: horizontalSide)
                spawnBaby(verticalSide: verticalSide, horizontalSide: -horizontalSide)
                babiesMade += 1; spawnTimer = 0
            }
        case 6:
            if spawnTimer % 100 == 0 {
                horizontalSide = Bool.random() ? 1 : -1
                if verticalSide == -1 {
                    spawnBaby(verticalSide: verticalSide, horizontalSide: -1)
                    spawnBaby(verticalSide: verticalSide, horizontalSide: 0)
                    spawnBaby(verticalSide: verticalSide, horizontalSide: 1)
                } else {
                    spawnBaby(verticalSide: verticalSide, horizontalSide: horizontalSide)
                    spawnBaby(verticalSide: verticalSide, horizontalSide: -horizontalSide)
                }
                babiesMade += 1; spawnTimer = 0
            }
        default:
            let period = max(1, 100 - maxDifficulty)
            if spawnTimer % period == 0 {
                spawnBaby(verticalSide: verticalSide, horizontalSide: -1)
                spawnBaby(verticalSide: verticalSide, horizontalSide: 0)
                spawnBaby(verticalSide: verticalSide, horizontalSide: 1)
                babiesMade += 1; spawnTimer = maxDifficulty; maxDifficulty = min(maxDifficulty + 1, 40)
            }
        }
    }

    private func handleGrab() {
        let mx = Double(pointerPos.x)
        let my = Double(pointerPos.y)
        if pointerDown && grabbedBaby == nil {
            if let idx = babies.indices.min(by: { hypot(babies[$0].x + 8 - mx, babies[$0].y + 8 - my) < hypot(babies[$1].x + 8 - mx, babies[$1].y + 8 - my) }) {
                let b = babies[idx]
                if mx >= b.x && mx <= b.x + 16 && my >= b.y && my <= b.y + 16 {
                    grabbedBaby = idx
                    grabX = mx - b.x
                    grabY = my - b.y
                    babies[idx].grabbed = true
                    FBAudio.shared.playSFX("sfxBitPlace")
                }
            }
        }
        pointerBegan = false
        if !pointerDown {
            if let g = grabbedBaby, babies.indices.contains(g) { babies[g].grabbed = false }
            grabbedBaby = nil
        }
        if let g = grabbedBaby, babies.indices.contains(g) {
            babies[g].grabbed = true
            babies[g].x = mx - grabX
            babies[g].y = min(119, max(16, my - grabY))
        }
    }

    private func stepBabies(state: FBGameState) {
        var i = 0
        while i < babies.count {
            if !babies[i].grabbed {
                // bounce X
                var nx = babies[i].x + babies[i].xSpeed
                if nx > 104 || nx <= 40 {
                    let step = babies[i].xSpeed >= 0 ? 0.25 : -0.25
                    var cx = babies[i].x
                    while !((cx + step) > 104 || (cx + step) <= 40) { cx += step }
                    babies[i].x = cx
                    babies[i].xSpeed *= -1
                } else {
                    babies[i].x = nx
                }
                // bounce Y
                var ny = babies[i].y + babies[i].ySpeed
                if ny > 120 || ny <= 16 {
                    let step = babies[i].ySpeed >= 0 ? 0.25 : -0.25
                    var cy = babies[i].y
                    while !((cy + step) > 120 || (cy + step) <= 16) { cy += step }
                    babies[i].y = cy
                    babies[i].ySpeed *= -1
                } else {
                    babies[i].y = ny
                }
            } else {
                // grabbed - check sort zones
                if babies[i].x <= 40 {
                    let wasBidybab = babies[i].isBidybab
                    babies.remove(at: i)
                    if let g = grabbedBaby { if g == i { grabbedBaby = nil } else if g > i { grabbedBaby = g - 1 } }
                    if wasBidybab {
                        babySpeed = -3; babyHappy = true; score += 1; state.tokens += 1; state.addTokensPerMinigame(id: 6, amount: 1)
                        FBAudio.shared.playSFX("sfxBitPlace") // 2.2.3 oMinigame_CircusSorter
                    } else {
                        dead = true; jumpscareType = true
                        FBAudio.shared.playSFX("sfxBitExplosion")
                    }
                    continue
                }
                if babies[i].x > 104 {
                    let wasBidybab = babies[i].isBidybab
                    babies.remove(at: i)
                    if let g = grabbedBaby { if g == i { grabbedBaby = nil } else if g > i { grabbedBaby = g - 1 } }
                    if !wasBidybab {
                        balloraSpeed = -3; balloraHappy = true; score += 1; state.tokens += 1; state.addTokensPerMinigame(id: 6, amount: 1)
                        FBAudio.shared.playSFX("sfxBitPlace") // 2.2.3 oMinigame_CircusSorter
                    } else {
                        dead = true; jumpscareType = false
                        FBAudio.shared.playSFX("sfxBitExplosion")
                    }
                    continue
                }
            }
            babies[i].timer -= 1
            if babies[i].timer == 0 {
                jumpscareType = !babies[i].isBidybab
                dead = true
                FBAudio.shared.playSFX("sfxBitExplosion")
                return
            }
            i += 1
        }
    }
}
