import UIKit

/// Native Endo Chase minigame ported from 2.2.3 GML
/// `oMinigame_EndoChase_*`, `oEndoChase_Player_*`, `oEndoChase_Enemy_*`,
/// `oEndoChase_Pellet_*`, `oEndoChase_BonusCupcake_*`.
/// Semantics: 19x21 maze, player movement, pellets/power pellets, 4 enemies with
/// scatter/chase targeting, vulnerable/eaten states, ghost house cooldown, bonus
/// cupcake, freeze frames, score/tokens/hi-score, win/reset/pause.
/// Simplified: maze/walls extracted from sEndoChase_MazeHitbox frames and rendered
/// as shapes (no 235 sprite frames ingested); enemy path choice simplified but keeps
/// target/direction rules; no moon/trophy/carnie hooks; no minigame-window gating.
final class EndoChaseScene: FBScene {
    let title = "Endo Chase"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 320, height: 288)

    private let mazeW = 19, mazeH = 21
    private let tile: CGFloat = 16

    private let wallStr = "111111111111111111110000000010000000011010111101011110101101001000100010010110110101111101011011000000000000000001110111011111011101110000000010000000011011011101011101101100101000000010100111010101101101010111100000100010000010100111011011011101011000100000001000101101010111110101011100100010001000100110110101010101011011000010001000100001101111011111011110110000000000000000011111111111111111111"
    private let pelletStr = "000000000000000000001111110001111111100101000000100001010010010111011101101000000000000010100100011011011111111110001000100000100010000110110101110111100000000010100010010001010101111101011000101010010010101000011111011101111101011000100100100010100111011111110111010010101000001010100011011101110111011001001010101010100100111101110111011110010000100000000001001111111111111111100000000000000000000"
    private let powerStr = "000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000100000000000000000000000000000000000000000000"
    private let ghostStr = "000000000000000000000000001100000000000000000010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"

    private struct Enemy {
        var x: CGFloat; var y: CGFloat
        var spawnX: CGFloat; var spawnY: CGFloat
        var dir: Int = 90
        var scatterX: CGFloat = 0; var scatterY: CGFloat = 0
        var targetX: CGFloat = 0; var targetY: CGFloat = 0
        var vulnerable = false
        var eaten = false
        var ghostHouseCooldown = 180
        var backwardsPass = false
        var enemyID = 0
        var simDebt: CGFloat = 0
    }

    private var initFlag = true
    private var paused = true
    private var won = false
    private var freezeFrames = 0
    private var score = 0
    private var scoreThisRound = 0
    private var tokensPaid = 0
    private var ghostCombo = 0
    private var lightsOnTimer = 0
    private var flickerTimer = 0
    private var chaseMode = false
    private var scatterDuration = 300
    private var modeSwitchTimer = 300

    private var walls: [Bool] = []
    private var pelletAlive: [Bool] = []
    private var powerPellet: [Bool] = []
    private var ghostHouse: [Bool] = []

    private var px: CGFloat = 144, py: CGFloat = 80
    private var pSpeedX: CGFloat = 0, pSpeedY: CGFloat = 0
    private var pDir: CGFloat = 0
    private var pWalk: CGFloat = 0
    private var pSimDebt: CGFloat = 0
    private var pSimSpeed: CGFloat = 1.33
    private let pBaseSpeed: CGFloat = 1.33
    private let pelletBoost: CGFloat = 0.0075
    private var pDeathFrames = 0

    private var enemies: [Enemy] = []
    private var bonus: (x: CGFloat, y: CGFloat, dir: Int, time: Int, frame: Int, simDebt: CGFloat, active: Bool)? = nil
    private var camX: CGFloat = 144, camY: CGFloat = 80

    private var inLeft=false,inRight=false,inUp=false,inDown=false

    func suspend() { paused = true; inLeft = false; inRight = false; inUp = false; inDown = false }
    func resume() {}
    func update(_ dt: TimeInterval) {
        if initFlag { initialize() }
        if paused { if freezeFrames < 2 { freezeFrames = 2 } else { freezeFrames += 1 }; return }
        if freezeFrames > 0 {
            freezeFrames -= 1
            // 2.2.3: freezeframe stops simulation, but death/reset timer still progresses.
            if pDeathFrames > 0 {
                pDeathFrames -= 1
                pDir += min(45, (1800 - pDir) / 10)
                if pDeathFrames == 0 { resetRound() }
            }
            return
        }

        if flickerTimer > 0 { flickerTimer -= 1 }
        if lightsOnTimer > 0 {
            lightsOnTimer -= 1
            if lightsOnTimer <= 0 {
                for i in enemies.indices { enemies[i].vulnerable = false }
                ghostCombo = 0
            }
        }
        modeSwitchTimer -= 1
        if modeSwitchTimer <= 0 {
            chaseMode = !chaseMode
            modeSwitchTimer = chaseMode ? 900 : scatterDuration
            if scatterDuration <= 0 { chaseMode = true }
            if chaseMode { for i in enemies.indices { enemies[i].backwardsPass = true } }
        }

        stepPlayer()
        stepEnemies()
        stepBonus()
        updateHiScores()
    }

    private func stepPlayer() {
        pSimDebt += pSimSpeed
        if pDeathFrames > 0 {
            pDeathFrames -= 1
            pDir += min(45, (1800 - pDir) / 10)
            if pDeathFrames == 0 { resetRound() }
            return
        }
        let reps = Int(floor(pSimDebt))
        for _ in 0..<max(0,reps) {
            let mx: CGFloat = (inRight ? 1:0) - (inLeft ? 1:0)
            let my: CGFloat = (inDown ? 1:0) - (inUp ? 1:0)
            if mx != 0 { pSpeedX = mx * 1 }
            if my != 0 { pSpeedY = my * 1 }
            // X
            if hitsWall(px + pSpeedX, py) {
                while !hitsWall(px + (pSpeedX >= 0 ? 0.25 : -0.25), py) { px += (pSpeedX >= 0 ? 0.25 : -0.25) }
                pSpeedX = 0; px = round(px)
            }
            px += pSpeedX; pWalk += abs(pSpeedX)
            // Y
            if hitsWall(px, py + pSpeedY) {
                while !hitsWall(px, py + (pSpeedY >= 0 ? 0.25 : -0.25)) { py += (pSpeedY >= 0 ? 0.25 : -0.25) }
                pSpeedY = 0; py = round(py)
            }
            py += pSpeedY; pWalk += abs(pSpeedY)
            if pSpeedX == 0 && pSpeedY == 0 { pWalk = 0 }
            if abs(pSpeedX) + abs(pSpeedY) != 0 {
                pDir = atan2(pSpeedY, pSpeedX) * 180 / .pi
                if pDir < 0 { pDir += 360 }
            }
            pSimDebt -= 1
        }
        if pSimSpeed > pBaseSpeed { pSimSpeed -= (pelletBoost * 2) / 60 }
        if pSimSpeed < pBaseSpeed { pSimSpeed = pBaseSpeed }
        collectPellets()
    }

    private func stepEnemies() {
        for i in enemies.indices {
            var e = enemies[i]
            let speedMult: CGFloat = 1.25
            let simSpeed: CGFloat = e.eaten ? speedMult*2 : (e.vulnerable ? speedMult/2 : speedMult)
            e.simDebt += simSpeed
            let reps = Int(floor(e.simDebt))
            for _ in 0..<max(0,reps) {
                if e.vulnerable || e.eaten { e.backwardsPass = false }
                let distP = hypot(px-e.x, py-e.y)
                if distP < 4 && !e.eaten {
                    if e.vulnerable {
                        e.eaten = true; e.vulnerable = false
                        FBAudio.shared.playSFX("sfxBitCollect")
                        pSimSpeed += pelletBoost * 2
                        freezeFrames = 15
                        ghostCombo += 1
                        earnPoints(Int(pow(2.0, Double(ghostCombo)) * 50))
                        if ghostCombo == 4 { FBAudio.shared.playSFX("sfxChildrenCheering") }
                        FBAudio.shared.playSFX("sfxBitPlace")
                    } else if pDeathFrames == 0 {
                        freezeFrames = 120
                        pDeathFrames = 120
                        pDir = 0
                        pSpeedX = 0; pSpeedY = 0
                        FBAudio.shared.playSFX("sfxBitFail")
                    }
                }
                let chasing = chaseMode && lightsOnTimer <= 0
                let inGhost = isGhostHouse(e.x, e.y)
                setTarget(&e)
                if !chasing { e.targetX = e.scatterX; e.targetY = e.scatterY }
                if inGhost && !e.eaten { e.targetX = e.spawnX; e.targetY = e.spawnY + 64; e.eaten = false }
                if e.eaten {
                    e.targetX = e.spawnX; e.targetY = e.spawnY
                    if hypot(e.x-e.targetX, e.y-e.targetY) <= 2 {
                        e.x = e.targetX; e.y = e.targetY; e.eaten = false; e.ghostHouseCooldown = 240
                    }
                }
                let wallCheckGhost = inGhost || e.eaten
                var shortestDir = 180
                var shortestDist: CGFloat = 99999
                var testDir = -90
                while testDir <= (e.backwardsPass ? 180 : 90) {
                    let nx = e.x + cos(CGFloat(e.dir + testDir) * .pi / 180)
                    let ny = e.y - sin(CGFloat(e.dir + testDir) * .pi / 180)
                    if hitsWall(nx, ny, allowGhostHouse: wallCheckGhost) { testDir += 90; continue }
                    let td: CGFloat = e.vulnerable ? CGFloat(Int.random(in: 0...128)) : hypot(nx-e.targetX, ny-e.targetY)
                    if td < shortestDist { shortestDist = td; shortestDir = testDir }
                    testDir += 90
                }
                e.backwardsPass = false
                e.dir += shortestDir
                if e.ghostHouseCooldown > 0 {
                    e.ghostHouseCooldown -= 1; e.dir = 270
                } else {
                    let rad = CGFloat(e.dir) * .pi / 180
                    e.x += cos(rad); e.y -= sin(rad)
                }
                e.simDebt -= 1
            }
            enemies[i] = e
        }
    }

    private func stepBonus() {
        guard var b = bonus, b.active else { return }
        let freezeframe = freezeFrames > 0
        b.simDebt += 1
        if freezeframe { b.simDebt = 0; bonus = b; return }
        let reps = Int(floor(b.simDebt))
        for _ in 0..<max(0,reps) {
            if hypot(px-b.x, py-b.y) < 4 {
                FBAudio.shared.playSFX("sfxBitCollect")
                earnPoints(1000)
                b.active = false; bonus = b; return
            }
            b.dir = bestDir(fromX: b.x, fromY: b.y, toX: px, toY: py, currentDir: b.dir, maximize: true, allowGhostHouse: false)
            let rad = CGFloat(b.dir) * .pi / 180
            b.x += cos(rad) * 0.5; b.y -= sin(rad) * 0.5
            b.simDebt -= 1; b.frame += 1; b.time -= 1
            if b.time <= 0 { b.active = false; bonus = b; return }
        }
        bonus = b
    }

    private func bestDir(fromX: CGFloat, fromY: CGFloat, toX: CGFloat, toY: CGFloat, currentDir: Int, maximize: Bool, allowGhostHouse: Bool) -> Int {
        var best = currentDir
        var bestDist: CGFloat = maximize ? -1 : 99999
        for td in [-90,0,90] {
            let nd = currentDir + td
            let nx = fromX + cos(CGFloat(nd) * .pi / 180)
            let ny = fromY - sin(CGFloat(nd) * .pi / 180)
            if hitsWall(nx, ny, allowGhostHouse: allowGhostHouse) { continue }
            let d = hypot(nx-toX, ny-toY)
            if maximize ? d > bestDist : d < bestDist { bestDist = d; best = nd }
        }
        return best
    }

    private func setTarget(_ e: inout Enemy) {
        switch e.enemyID {
        case 0:
            e.targetX = px; e.targetY = py
        case 1:
            let lead = enemies.indices.contains(0) ? enemies[0] : e
            let tx = px + cos(pDir * .pi / 180) * 16
            let ty = py - sin(pDir * .pi / 180) * 16
            let fd = hypot(lead.x-tx, lead.y-ty)
            let fa = atan2(-(ty-lead.y), tx-lead.x)
            e.targetX = tx + cos(fa) * fd; e.targetY = ty - sin(fa) * fd
        case 2:
            e.targetX = px + cos(pDir * .pi / 180) * 32
            e.targetY = py - sin(pDir * .pi / 180) * 32
        default:
            if hypot(px-e.x, py-e.y) < 128 { e.targetX = e.spawnX; e.targetY = e.spawnY }
            else { e.targetX = px; e.targetY = py }
        }
    }

    private func collectPellets() {
        let col = Int(round(px / tile)); let row = Int(round(py / tile))
        guard col >= 0, col < mazeW, row >= 0, row < mazeH else { return }
        let idx = row*mazeW+col
        if pelletAlive[idx] {
            pelletAlive[idx] = false
            if powerPellet[idx] {
                powerPelletActivate(); earnPoints(50); FBAudio.shared.playSFX("sfxBitBoost")
            } else {
                earnPoints(10); FBAudio.shared.playSFX("sfxBump")
            }
            let remaining = pelletAlive.enumerated().filter { $0.element }.count
            if remaining == 0 {
                FBAudio.shared.playSFX("sfxBitBoost")
                earnPoints(1500)
                won = true; freezeFrames = 120; pDeathFrames = 120
            }
            if remaining == 50 {
                // bonus cupcake
                let spawn = findGhostSpawn(1)
                bonus = (x: spawn.x, y: spawn.y - 32, dir: 90, time: 900, frame: 0, simDebt: 0, active: true)
                FBAudio.shared.playSFX("sfxBitThud")
            }
            pSimSpeed += pelletBoost
            scatterDuration = max(scatterDuration - Int(1.5), 0)
        }
    }

    private func powerPelletActivate() {
        if lightsOnTimer == 0 { flickerTimer = 30 }
        lightsOnTimer = 450
        ghostCombo = 0
        for i in enemies.indices { enemies[i].dir = (enemies[i].dir + 180) % 360; enemies[i].vulnerable = true }
    }

    private func earnPoints(_ amount: Int) {
        score += amount / 10
        scoreThisRound += amount / 10
        let targetTokens = Int(floor(Double(score) / 10.0))
        if targetTokens > tokensPaid {
            let add = targetTokens - tokensPaid
            FBGameState.shared.tokens += add
            FBGameState.shared.addTokensPerMinigame(id: 15, amount: add)
            tokensPaid = targetTokens
        }
    }

    private func updateHiScores() {
        let state = FBGameState.shared
        if score > state.hiScores[15] { state.setRunHiScore(id: 15, value: score) }
        let overall = state.records.hiScoresOverall.count > 15 ? state.records.hiScoresOverall[15] : 0
        if score > overall { state.setOverallHiScore(id: 15, value: score) }
    }

    private func hitsWall(_ x: CGFloat, _ y: CGFloat, allowGhostHouse: Bool = false) -> Bool {
        let c = Int(floor(x / tile)), r = Int(floor(y / tile))
        guard c >= 0, c < mazeW, r >= 0, r < mazeH else { return true }
        let idx = r*mazeW+c
        if walls[idx] { return true }
        if !allowGhostHouse && ghostHouse[idx] { return true }
        return false
    }
    private func isGhostHouse(_ x: CGFloat, _ y: CGFloat) -> Bool {
        let c = Int(floor(x / tile)), r = Int(floor(y / tile))
        guard c >= 0, c < mazeW, r >= 0, r < mazeH else { return false }
        return ghostHouse[r*mazeW+c]
    }

    private func findGhostSpawn(_ enemyIndex: Int) -> (x: CGFloat, y: CGFloat) {
        var count = 0
        for r in 0..<mazeH { for c in 0..<mazeW { if ghostHouse[r*mazeW+c] { if count == enemyIndex { return (CGFloat(c)*tile, CGFloat(r)*tile) }; count += 1 } } }
        return (144,80)
    }

    private func initialize() {
        walls = wallStr.map { $0 == "1" }
        pelletAlive = pelletStr.map { $0 == "1" }
        powerPellet = powerStr.map { $0 == "1" }
        ghostHouse = ghostStr.map { $0 == "1" }
        // Also ensure ghost house tiles are not pellets (already in data)
        px = 144; py = 80; pSpeedX = 0; pSpeedY = 0; pDir = 0; pWalk = 0; pSimDebt = 0; pSimSpeed = pBaseSpeed; pDeathFrames = 0
        score = 0; scoreThisRound = 0; tokensPaid = 0; ghostCombo = 0
        inLeft = false; inRight = false; inUp = false; inDown = false
        lightsOnTimer = 0; flickerTimer = 0; chaseMode = false; scatterDuration = 300; modeSwitchTimer = 300
        freezeFrames = 0; won = false; paused = true
        camX = px; camY = py
        enemies = []
        var ghostCount = 0
        for r in 0..<mazeH { for c in 0..<mazeW { if ghostHouse[r*mazeW+c] {
            let ex = CGFloat(c)*tile, ey = CGFloat(r)*tile
            let scatterX: CGFloat = (ghostCount % 2 == 1) ? 0 : CGFloat(mazeW*Int(tile))
            let scatterY: CGFloat = ((ghostCount / 2) % 2 == 1) ? CGFloat(mazeW*Int(tile)) : 0
            enemies.append(Enemy(x: ex, y: ey, spawnX: ex, spawnY: ey, scatterX: scatterX, scatterY: scatterY, ghostHouseCooldown: (ghostCount+1)*120, enemyID: ghostCount))
            ghostCount += 1
            if ghostCount >= 4 { break }
        }}; if ghostCount >= 4 { break } }
        bonus = nil
        initFlag = false
    }

    private func resetRound() {
        let carryScore = won ? score : 0
        initialize()
        score = carryScore
        tokensPaid = Int(floor(Double(carryScore) / 10.0))
        paused = true
    }

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
            if paused { inLeft = false; inRight = false; inUp = false; inDown = false }
        case .primary, .extra:
            if paused { paused = false }
        case .left:
            if paused { paused = false }
            inLeft = true; inRight = false
        case .right:
            if paused { paused = false }
            inRight = true; inLeft = false
        case .up:
            if paused { paused = false }
            inUp = true; inDown = false
        case .down:
            if paused { paused = false }
            inDown = true; inUp = false
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            if phase == .began || phase == .moved {
                if paused { paused = false }
                // 2.2.3 touch: steer toward pointer relative to player screen position.
                let dx = p.x - (px - camX + surface.width / 2)
                let dy = p.y - (py - camY + surface.height / 2)
                if abs(dx) > abs(dy) {
                    if dx < -4 { inLeft = true; inRight = false }
                    else if dx > 4 { inRight = true; inLeft = false }
                } else {
                    if dy < -4 { inUp = true; inDown = false }
                    else if dy > 4 { inDown = true; inUp = false }
                }
            } else if phase == .ended || phase == .cancelled {
                inLeft = false; inRight = false; inUp = false; inDown = false
            }
        default: break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initFlag { initialize() }

        FBRenderer.fill(UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), rect: r, context: context)
        camX = clamp(px, 152, CGFloat(mazeW*16) - 152)
        camY = clamp(py, 136, CGFloat(mazeH*16) - 136)
        let ox = camX - 160
        let oy = camY - 144

        let lightsOn = lightsOnTimer > 0
        var flicker = (Int(floor(Double(flickerTimer)/5.0)) % 2) != 0
        if lightsOnTimer <= 180 && lightsOnTimer > 0 {
            let div = lightsOnTimer <= 60 ? 10 : 30
            if (Int(floor(Double(lightsOnTimer)/Double(div))) % 2) != 0 { flicker = true }
        }
        let wallColor = lightsOn ? (flicker ? UIColor.cyan : UIColor.green) : UIColor(red: 0, green: 0.6, blue: 0.7, alpha: 1)

        // walls
        for row in 0..<mazeH { for col in 0..<mazeW {
            let idx = row*mazeW+col
            let dx = r.origin.x + (CGFloat(col)*tile - ox) * s
            let dy = r.origin.y + (CGFloat(row)*tile - oy) * s
            let rect = CGRect(x: dx, y: dy, width: tile*s, height: tile*s)
            if walls[idx] {
                FBRenderer.fill(wallColor.withAlphaComponent(0.25), rect: rect, context: context)
                FBRenderer.stroke(wallColor, rect: rect.insetBy(dx: 1*s, dy: 1*s), width: 1*s, context: context)
            } else if ghostHouse[idx] {
                FBRenderer.stroke(UIColor.magenta.withAlphaComponent(0.5), rect: rect.insetBy(dx: 2*s, dy: 2*s), width: 1*s, context: context)
            }
        }}

        // pellets
        for row in 0..<mazeH { for col in 0..<mazeW {
            let idx = row*mazeW+col
            if pelletAlive[idx] {
                let cx = r.origin.x + (CGFloat(col)*tile + tile/2 - ox) * s
                let cy = r.origin.y + (CGFloat(row)*tile + tile/2 - oy) * s
                let rad: CGFloat = powerPellet[idx] ? 4*s : 1.5*s
                FBRenderer.fill(.white, rect: CGRect(x: cx-rad, y: cy-rad, width: rad*2, height: rad*2), context: context)
            }
        }}

        // bonus
        if let b = bonus, b.active {
            let bx = r.origin.x + (b.x - ox) * s
            let by = r.origin.y + (b.y - oy - 4) * s
            FBRenderer.fill(.systemPink, rect: CGRect(x: bx-4*s, y: by-4*s, width: 8*s, height: 8*s), context: context)
        }

        // enemies
        for e in enemies {
            let ex = r.origin.x + (e.x - ox) * s
            let ey = r.origin.y + (e.y - oy) * s
            let colr: UIColor
            if e.eaten { colr = .gray }
            else if e.vulnerable { colr = flicker ? .white : .blue }
            else { colr = [UIColor.red, .cyan, .yellow, .orange][max(0,min(3,e.enemyID))] }
            FBRenderer.fill(colr, rect: CGRect(x: ex-6*s, y: ey-6*s, width: 12*s, height: 12*s), context: context)
        }

        // player
        if pDeathFrames <= 0 || pDeathFrames > 60 {
            let prx = r.origin.x + (px - ox) * s
            let pry = r.origin.y + (py - oy) * s
            FBRenderer.fill(.green, rect: CGRect(x: prx-5*s, y: pry-5*s, width: 10*s, height: 10*s), context: context)
        } else {
            let prx = r.origin.x + (px - ox) * s
            let pry = r.origin.y + (py - oy) * s
            FBRenderer.fill(.white.withAlphaComponent(0.6), rect: CGRect(x: prx-6*s, y: pry-6*s, width: 12*s, height: 12*s), context: context)
        }

        // HUD
        FBRenderer.fill(UIColor(red: 51/255, green: 43/255, blue: 0, alpha: 1), rect: CGRect(x: r.origin.x, y: r.origin.y + 272*s, width: 320*s, height: 16*s), context: context)
        FBRenderer.text("SCORE: \(score)", at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 277*s), size: 7*s, color: UIColor(red: 0, green: 239/255, blue: 208/255, alpha: 1), context: context)
        if paused {
            FBRenderer.fill(UIColor(red: 51/255, green: 43/255, blue: 0, alpha: 1), rect: CGRect(x: r.origin.x, y: r.origin.y + 136*s, width: 320*s, height: 16*s), context: context)
            FBRenderer.text("TAP TO UNPAUSE", at: CGPoint(x: r.origin.x + 160*s, y: r.origin.y + 141*s), size: 8*s, color: UIColor(red: 0, green: 239/255, blue: 208/255, alpha: 1), align: .center, context: context)
        }
        if won && pDeathFrames > 0 {
            FBRenderer.text("ROUND CLEAR!", at: CGPoint(x: r.origin.x + 160*s, y: r.origin.y + 120*s), size: 10*s, color: .yellow, align: .center, context: context)
        }
    }

    private func clamp(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(hi, max(lo, v)) }
}
