import UIKit

/// Native Tipsy Tapper minigame ported from 2.2.3 GML
/// `oMinigame_TipsyTapper_*`, `oTT_Customer_*`, `oTT_Mug_*`.
/// Semantics: 4 alleys; move Tipsy by pointer Y/up-down; hold pour to fill mug,
/// release full mug to throw left; customers advance, drink, return mugs; catch
/// return mug or customer exit for score/tokens; dropped mug or customer reaching
/// counter causes death/reset.
/// Simplified: guard sprites not imported (colored placeholders), moon/trophy/
/// carnie hooks not ported, mouse-hold mapped to pointer/primary hold state.
final class TipsyTapperScene: FBScene {
    let title = "Tipsy Tapper"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Customer {
        var x: CGFloat
        var y: CGFloat
        var drinking: Double = 0
        var posTarget: CGFloat = 8
        var pushBack: CGFloat = 32
        var hp: Int = 0
        var alley: Int = 0
        var identity: Int = 0
        var moveTimer: Double = 2
        var imageIndex: Int = 0
    }
    private struct Mug {
        var x: CGFloat
        var y: CGFloat
        var speed: CGFloat
        var alley: Int
        var imageIndex: Int = 4
    }

    private var initializeRunFlag = true
    private var paused = true
    private var score = 0
    private var customersPerAlley = [Int](repeating: 0, count: 4)
    private var crackX: CGFloat = -8
    private var crackY: CGFloat = -8
    private var deathFrames = 0
    private var drinkFill: CGFloat = 0
    private var alley = 0
    private var throwFrames = 0
    private var customerSpawnTimer: Double = 1
    private var tipsyX: CGFloat = 0
    private var tipsyY: CGFloat = 0
    private var customersSpawned = 0
    private var customerIdentities: [Int] = Array(0..<22)
    private var customers: [Customer] = []
    private var mugs: [Mug] = []
    private var holdingPour = false
    private var pointerDown = false

    func update(_ dt: TimeInterval) {}

    func suspend() { paused = true; holdingPour = false; pointerDown = false }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
        case .up:
            if !paused && deathFrames <= 0 { alley = max(0, alley - 1); throwFrames = 0 }
        case .down:
            if !paused && deathFrames <= 0 { alley = min(3, alley + 1); throwFrames = 0 }
        case .primary, .secondary, .extra, .left, .right:
            if paused { paused = false; return }
            guard !paused, deathFrames <= 0 else { return }
            if drinkFill >= 1 { holdingPour = false } else { holdingPour = true }
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            let mousedAlley = min(3, max(0, Int(floor(p.y / 32))))
            if phase == .began {
                if paused { paused = false; holdingPour = false; pointerDown = false; return }
                if !paused && deathFrames <= 0 {
                    if mousedAlley != alley { throwFrames = 0; alley = mousedAlley }
                    pointerDown = true
                    holdingPour = true
                }
            } else if phase == .moved {
                if !paused && deathFrames <= 0 && mousedAlley != alley { throwFrames = 0; alley = mousedAlley }
            } else if phase == .ended || phase == .cancelled {
                pointerDown = false
                holdingPour = false
            }
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { initializeRun() }

        FBRenderer.fill(UIColor(red: 40/255, green: 20/255, blue: 10/255, alpha: 1), rect: r, context: context)
        // counters
        for i in 0..<4 {
            let y = r.origin.y + CGFloat(i * 32 + 24) * s
            FBRenderer.fill(UIColor(red: 90/255, green: 50/255, blue: 20/255, alpha: 1), rect: CGRect(x: r.origin.x, y: y, width: 120*s, height: 8*s), context: context)
        }

        let running = !paused && deathFrames <= 0
        if running {
            stepRunning()
        }

        // Tipsy position easing
        tipsyX += (((104 + CGFloat(8 * alley)) - tipsyX) / 1)
        tipsyY += (((26 + CGFloat(32 * alley)) - tipsyY) / 1)
        var tipsyImage = 0
        if running { tipsyImage = 0 }
        if throwFrames > 0 { tipsyImage = 2 }
        if deathFrames > 0 { tipsyImage = 3 }
        // draw Tipsy placeholder
        let tx = r.origin.x + (tipsyX + ((deathFrames > 60) ? CGFloat(((Int(floor(Double(deathFrames)/2)) % 2) == 0) ? 1 : -1) : 0)) * s
        let ty = r.origin.y + tipsyY * s
        let tipsyColor: UIColor = tipsyImage == 3 ? .red : (tipsyImage == 1 ? .cyan : .green)
        FBRenderer.fill(tipsyColor, rect: CGRect(x: tx - 4*s, y: ty - 8*s, width: 8*s, height: 16*s), context: context)

        if drinkFill > 0 {
            let mugX = tx + 12*s
            let mugY = ty - 2*s
            FBRenderer.fill(.white, rect: CGRect(x: mugX - 4*s, y: mugY - 8*s, width: 8*s, height: 10*s), context: context)
            let fillH = 10 * drinkFill
            FBRenderer.fill(.brown, rect: CGRect(x: mugX - 3*s, y: mugY - 7*s + (10-fillH)*s, width: 6*s, height: fillH*s), context: context)
        }

        // customers
        for c in customers {
            let cx = r.origin.x + c.x * s
            let cy = r.origin.y + c.y * s
            let col = UIColor(hue: CGFloat(c.identity % 12) / 12.0, saturation: 0.7, brightness: 0.9, alpha: 1)
            FBRenderer.fill(col, rect: CGRect(x: cx - 5*s, y: cy - 10*s, width: 10*s, height: 14*s), context: context)
            if c.drinking > 0 {
                FBRenderer.fill(.white, rect: CGRect(x: cx + 4*s, y: cy - 1*s, width: 4*s, height: 4*s), context: context)
            } else {
                FBRenderer.fill(.gray, rect: CGRect(x: cx - 3*s, y: cy - 16*s, width: 6*s, height: 4*s), context: context)
            }
        }
        // mugs
        for m in mugs {
            let mx = r.origin.x + m.x * s
            let my = r.origin.y + m.y * s
            let col: UIColor = m.speed < 0 ? .white : .lightGray
            FBRenderer.fill(col, rect: CGRect(x: mx - 3*s, y: my - 3*s, width: 6*s, height: 6*s), context: context)
        }

        FBRenderer.text("\(score)", at: CGPoint(x: r.origin.x + 156*s, y: r.origin.y + 2*s), size: 8*s, color: .white, align: .right, context: context)

        if paused {
            FBRenderer.fill(UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1), rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("PAUSED", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 69*s), size: 8*s, color: UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1), align: .center, context: context)
        }
        if deathFrames > 0 {
            deathFrames -= 1
            FBRenderer.fill(.red, rect: CGRect(x: r.origin.x + crackX*s, y: r.origin.y + crackY*s, width: 8*s, height: 8*s), context: context)
            if deathFrames == 0 { initializeRunFlag = true }
        }
        // button presses auto-release next frame for simplicity
        if holdingPour && !paused && deathFrames <= 0 {
            // keep holding while pointer/button is held; for non-pointer actions, release after throw/fill logic handled below
        }
    }

    private func initializeRun() {
        customers.removeAll(); mugs.removeAll()
        score = 0
        customersPerAlley = [Int](repeating: 0, count: 4)
        paused = true
        crackX = -8; crackY = -8
        deathFrames = 0
        drinkFill = 0
        alley = 0
        throwFrames = 0
        customerSpawnTimer = 1
        tipsyX = 0; tipsyY = 0
        customersSpawned = 0
        customerIdentities = Array(0..<22).shuffled()
        holdingPour = false
        initializeRunFlag = false
    }

    private func stepRunning() {
        // Pour/fill/throw. Button latch: if full and not pointer-held, release to throw.
        if holdingPour && drinkFill >= 1 && !pointerDown {
            holdingPour = false
        }
        if holdingPour {
            let wasFull = drinkFill >= 1
            if drinkFill == 0 { FBAudio.shared.playSFX("sfxBitPlace") }
            drinkFill = min(drinkFill + (1/15), 1)
            if drinkFill >= 1 && !wasFull { FBAudio.shared.playSFX("sfxBitThud") }
        } else if drinkFill >= 1 {
            FBAudio.shared.playSFX("sfxBitDash")
            drinkFill = 0
            throwFrames = 15
            mugs.append(Mug(x: tipsyX - 8, y: tipsyY + 6, speed: -3, alley: alley, imageIndex: 4))
        }
        if throwFrames > 0 { throwFrames -= 1 }

        // Spawn
        customerSpawnTimer -= 1.0/60.0
        if customers.isEmpty { customerSpawnTimer = 0 }
        if customerSpawnTimer <= 0 && customers.count < 8 {
            let startPos = CGFloat(Int(round(lerp(8, 24, min(Double(score) / 100.0, 1)))))
            let spawnsAtATime = min(4, max(1, 1 + Int(round(Double.random(in: Double(Int(floor(Double(score)/10.0))) ... Double(score)/10.0)))))
            let pushPower = CGFloat(Int(round(lerp(48, 24, min(Double(score) / 100.0, 1)))))
            for c in 0..<spawnsAtATime {
                let customerID = customerIdentities[customersSpawned % max(1, customerIdentities.count)]
                customersSpawned += 1
                let bulkLikelihood = max(1, Int(round(lerp(8, 1, min(Double(score) / 100.0, 1)))))
                var alleyChosen = Int.random(in: 0...3)
                if customersPerAlley[alleyChosen] >= 3 { alleyChosen = findLowestAlley() }
                var cust = Customer(x: CGFloat((-16 * spawnsAtATime) + (c * 16)), y: -16)
                cust.alley = alleyChosen
                cust.posTarget = startPos + CGFloat(16 * c)
                cust.pushBack = pushPower
                cust.hp = (Int.random(in: 0...bulkLikelihood) == 0) ? 1 : 0
                cust.identity = customerID
                cust.moveTimer = 2
                customers.append(cust)
                customersPerAlley[alleyChosen] += 1
            }
            customerSpawnTimer = lerp(2, 1, min(Double(score) / 100.0, 1)) * Double(customers.count)
        }

        stepCustomers()
        stepMugs()
    }

    private func stepCustomers() {
        var i = 0
        while i < customers.count {
            var c = customers[i]
            if c.drinking <= 0 {
                if abs(c.x - c.posTarget) < 0.5 { c.x = c.posTarget }
                else { c.x += (c.posTarget > c.x ? 0.5 : -0.5) }
            } else {
                let delta = clamp((c.posTarget - c.x) / 10, -2, 2)
                c.x += delta
            }
            if c.x == c.posTarget {
                c.moveTimer -= 1.0/60.0
                if c.moveTimer <= 0 {
                    c.moveTimer = 2
                    c.posTarget += 16
                }
                c.imageIndex = (Int(floor(c.moveTimer * 2)) % 2 != 0) ? 0 : 3
            } else {
                switch Int(floor(32 + (c.x / 4))) % 4 {
                case 0, 2: c.imageIndex = 0
                case 1: c.imageIndex = 1
                case 3: c.imageIndex = 2
                default: c.imageIndex = 0
                }
            }
            if c.drinking > 0 {
                c.imageIndex = 3
                c.drinking -= 1.0/60.0
                if c.drinking <= 0 {
                    c.moveTimer = 2
                    mugs.append(Mug(x: c.x, y: c.y, speed: 0.5, alley: c.alley, imageIndex: 0))
                    FBAudio.shared.playSFX("sfxBitThud")
                    c.posTarget = c.x
                }
            }
            c.y = CGFloat(c.alley * 32 + 26)
            if c.posTarget <= -8 && c.x <= -8 {
                customersPerAlley[c.alley] -= 1
                earnPoints()
                customers.remove(at: i)
                continue
            }
            if c.x > CGFloat(104 + (8 * c.alley)) {
                die(crackX: -8, crackY: -8)
                return
            }
            if c.posTarget <= 0 { c.posTarget = -16 }
            customers[i] = c
            i += 1
        }
    }

    private func stepMugs() {
        var i = 0
        while i < mugs.count {
            var m = mugs[i]
            if m.speed < 0 && (m.x + m.speed) < 8 {
                die(crackX: 8, crackY: m.y)
                mugs.remove(at: i)
                return
            }
            if m.x > -8 && m.x < 160 {
                m.x += m.speed
            } else {
                mugs.remove(at: i)
                continue
            }
            if m.speed > 0 {
                if abs(m.x - tipsyX) < 16 && m.alley == alley {
                    FBAudio.shared.playSFX("sfxBitThud")
                    earnPoints()
                    mugs.remove(at: i)
                    continue
                } else if m.x > CGFloat(112 + (8 * m.alley)) {
                    die(crackX: m.x, crackY: m.y)
                    mugs.remove(at: i)
                    return
                }
            }
            // mug-customer collision (speed<0)
            if m.speed < 0 {
                var hit = false
                for j in 0..<customers.count {
                    if customers[j].drinking <= 0 && customers[j].alley == m.alley && abs(customers[j].x - m.x) < 8 {
                        FBAudio.shared.playSFX("sfxBitCrunch")
                        var cust = customers[j]
                        cust.drinking = 2
                        let divisor: CGFloat = cust.hp > 0 ? 2 : (cust.hp < 0 ? 0.5 : 1)
                        cust.posTarget = round(cust.x - (cust.pushBack / divisor))
                        cust.hp -= 1
                        customers[j] = cust
                        mugs.remove(at: i)
                        hit = true
                        break
                    }
                }
                if hit { continue }
            }
            m.imageIndex = (m.speed < 0) ? 4 : (Int(floor(m.x / 8)) % 4)
            m.y = CGFloat(m.alley * 32 + 32)
            mugs[i] = m
            i += 1
        }
    }

    private func earnPoints() {
        let state = FBGameState.shared
        state.tokens += 1
        state.addTokensPerMinigame(id: 11, amount: 1)
        score += 1
        if state.hiScores[11] < score { state.setRunHiScore(id: 11, value: score) }
        let overall = state.records.hiScoresOverall.count > 11 ? state.records.hiScoresOverall[11] : 0
        if score > overall { state.setOverallHiScore(id: 11, value: score) }
    }

    private func die(crackX: CGFloat, crackY: CGFloat) {
        guard deathFrames <= 0 else { return }
        FBAudio.shared.playSFX("sfxBitFail")
        deathFrames = 120
        self.crackX = crackX
        self.crackY = crackY
        holdingPour = false
    }

    private func findLowestAlley() -> Int {
        var alley = Int.random(in: 0...3)
        var smallest = 999
        var ret = alley
        for _ in 0..<3 {
            if customersPerAlley[alley] < smallest {
                smallest = customersPerAlley[alley]
                ret = alley
            }
            alley = (alley + 1) % 4
        }
        return ret
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
    private func clamp(_ v: CGFloat, _ _min: CGFloat, _ _max: CGFloat) -> CGFloat { min(_max, max(_min, v)) }
}
