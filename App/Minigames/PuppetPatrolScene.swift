import UIKit

/// Native Puppet Patrol minigame ported from 2.2.3 GML
/// `oMinigame_PuppetPatrol_Create/Step/Draw/Destroy.gml` + `oPP_Kids_*`.
/// Semantics: kids spawn alternating sides and walk inward; player holds
/// right/secondary to shine flashlight (drains Power, recharges when off);
/// radar sweeps. Click the requested kid color for score/tokens/streak; crying
/// kid (color 3) gives bonus and counts as right; wrong click resets streak.
/// Simplified: sPP sprites not in curated manifest (placeholder shapes), no
/// masked-surface GPU trick (darkness overlay with flashlight/radar holes).
final class PuppetPatrolScene: FBScene {
    let title = "Puppet Patrol"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Kid {
        var x: CGFloat
        var y: CGFloat
        var direction: CGFloat
        var color: Int // 0-2 normal, 3 crying
        var stunned: Bool = false
        var frame: Int = 0
        var yOffset: CGFloat = 0
        var ySpeed: CGFloat = 0
        var rightKid: Bool = false
    }

    private var kids: [Kid] = []
    private var frame = 0
    private var side: CGFloat = 1
    private var kidsSpawned = 0
    private var flashlightRadius: CGFloat = 0
    private var desiredKid = 0
    private var cooldown = 0
    private var happy = true
    private var speechBubbleOffset: CGFloat = 0
    private var power: CGFloat = 160
    private var recharging = false
    private var radarX: CGFloat = 0
    private var score = 0
    private var spawnHeightArray: [Int] = Array(1...11)
    private var kidBag: [Int] = []
    private var kidBagPos = 0
    private var paused = false
    private var streak = 0
    private var timer: Double = 0
    private var initialized = false
    private var flashlightHeld = false

    func update(_ dt: TimeInterval) {}

    func suspend() { paused = true }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
        case .secondary(let down):
            flashlightHeld = down
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            if phase == .began { handleClick(at: p) }
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if !initialized { initializeRun() }
        if !paused { step() }

        let light = UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1)
        let dark = UIColor(red: 8/255, green: 24/255, blue: 32/255, alpha: 1)

        // Dark background + lit areas approximation.
        FBRenderer.fill(dark, rect: r, context: context)

        // Draw kids and background elements inside lit mask by drawing then overlaying darkness with holes.
        // Background placeholder.
        FBRenderer.fill(UIColor(red: 20/255, green: 45/255, blue: 55/255, alpha: 1), rect: r, context: context)
        drawKids(in: context, origin: r.origin, scale: s, lit: true)

        // Darkness overlay with radar/flashlight holes.
        context.saveGState()
        context.addRect(r)
        let radarRect = CGRect(x: r.origin.x + (radarX - 8) * s, y: r.origin.y, width: 8 * s, height: 144 * s)
        context.addRect(radarRect)
        let flashCenter = CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 56*s)
        context.addEllipse(in: CGRect(x: flashCenter.x - flashlightRadius*s, y: flashCenter.y - flashlightRadius*s,
                                      width: flashlightRadius*2*s, height: flashlightRadius*2*s))
        context.clip(using: .evenOdd)
        FBRenderer.fill(UIColor(white: 0, alpha: 0.82), rect: r, context: context)
        context.restoreGState()

        // UI overlay (always visible)
        FBRenderer.fill(UIColor(white: 0, alpha: 0.55), rect: CGRect(x: r.origin.x, y: r.origin.y + 112*s, width: 160*s, height: 32*s), context: context)
        if !(recharging && (Int(floor(Double(frame) / 8.0)) % 2) == 0) {
            let pw = floor(power / 2)
            FBRenderer.fill(light, rect: CGRect(x: r.origin.x + 76*s, y: r.origin.y + 132*s, width: pw*s, height: 7*s), context: context)
        }
        FBRenderer.text("Score: \(score)", at: CGPoint(x: r.origin.x + 76*s, y: r.origin.y + 117*s), size: 6*s, color: light, context: context)
        // Puppet placeholder
        var puppetImage = Int(floor(Double(frame) / 16.0)) % 2
        if streak >= 5 { puppetImage = (Int(floor(Double(frame) / 16.0)) % 2) + 6 }
        if desiredKid == -1 {
            if happy { puppetImage = (Int(floor(Double(frame) / 8.0)) % 2) + 2 }
            else { puppetImage = (Int(floor(Double(frame) / 8.0)) % 2) + 4 }
        }
        let pupColor: UIColor = desiredKid == -1 ? (happy ? .green : .red) : .white
        FBRenderer.fill(pupColor.withAlphaComponent(0.8), rect: CGRect(x: r.origin.x + 4*s, y: r.origin.y + 120*s, width: 24*s, height: 24*s), context: context)
        FBRenderer.text("P\(puppetImage)", at: CGPoint(x: r.origin.x + 8*s, y: r.origin.y + 128*s), size: 6*s, color: .black, context: context)
        // Speech bubble / desired kid
        let bubbleY = 144 + speechBubbleOffset
        FBRenderer.fill(UIColor.white.withAlphaComponent(0.9), rect: CGRect(x: r.origin.x + 32*s, y: r.origin.y + (bubbleY - 20)*s, width: 28*s, height: 18*s), context: context)
        if desiredKid != -1 {
            let kidColor = kidDisplayColor(desiredKid)
            FBRenderer.fill(kidColor, rect: CGRect(x: r.origin.x + 40*s, y: r.origin.y + (bubbleY - 17)*s, width: 10*s, height: 10*s), context: context)
        }
    }

    private func drawKids(in context: CGContext, origin: CGPoint, scale s: CGFloat, lit: Bool) {
        for kid in kids {
            let kx = origin.x + round(kid.x) * s
            let ky = origin.y + (kid.y + kid.yOffset) * s
            let color = kidDisplayColor(kid.color)
            let w: CGFloat = 10*s, h: CGFloat = 12*s
            FBRenderer.fill(color, rect: CGRect(x: kx - w/2, y: ky - h/2, width: w, height: h), context: context)
            if kid.stunned {
                FBRenderer.stroke(.white, rect: CGRect(x: kx - w/2, y: ky - h/2, width: w, height: h), width: 1, context: context)
            }
        }
    }

    private func kidDisplayColor(_ color: Int) -> UIColor {
        switch color {
        case 0: return UIColor(red: 0.9, green: 0.3, blue: 0.3, alpha: 1)
        case 1: return UIColor(red: 0.3, green: 0.8, blue: 0.4, alpha: 1)
        case 2: return UIColor(red: 0.3, green: 0.5, blue: 0.95, alpha: 1)
        case 3: return UIColor(red: 0.7, green: 0.7, blue: 0.7, alpha: 1)
        default: return .white
        }
    }

    private func initializeRun() {
        kids.removeAll()
        frame = 0
        side = 1
        kidsSpawned = 0
        flashlightRadius = 0
        desiredKid = 0
        cooldown = 0
        happy = true
        speechBubbleOffset = 0
        power = 160
        recharging = false
        radarX = 0
        score = 0
        spawnHeightArray = Array(1...11)
        kidBag = []
        for _ in 0..<8 { kidBag.append(contentsOf: [0,1,2]) }
        kidBag.append(3)
        kidBag.shuffle()
        kidBagPos = 0
        paused = false
        streak = 0
        timer = 0
        initialized = true
        flashlightHeld = false
    }

    private func step() {
        // GML Step
        if frame >= 32 {
            let spawnX: CGFloat = 80 + (96 * side)
            if kidsSpawned == 0 { spawnHeightArray.shuffle() }
            let y = CGFloat((spawnHeightArray[kidsSpawned] * 8) + 8)
            let color = kidBag[kidBagPos]
            kids.append(Kid(x: spawnX, y: y, direction: sign(80 - spawnX), color: color))
            side *= -1
            kidsSpawned = kidsSpawned % spawnHeightArray.count
            kidBagPos += 1
            if kidBagPos >= kidBag.count {
                kidBag.shuffle()
                kidBagPos = 0
            }
            frame = 0
        }

        // Flashlight
        if flashlightHeld && power > 0 && !recharging {
            flashlightRadius += 0.5
            power -= 1
            if power <= 0 { power = 0; recharging = true }
        } else {
            flashlightRadius -= (flashlightRadius / 2)
            if !(cooldown > 0 && !happy) {
                power = min(power + 0.33, 160)
            }
            if power >= 80 { recharging = false }
        }

        if cooldown > 0 {
            cooldown -= 1
            if cooldown == 0 {
                desiredKid = Int.random(in: 0...2)
                speechBubbleOffset = 32
            }
            speechBubbleOffset += (speechBubbleOffset + 1)
        } else {
            speechBubbleOffset -= (speechBubbleOffset / 5)
        }

        frame += 1
        timer = min(timer + (1.0/60.0), 30)
        radarX = (radarX + 1).truncatingRemainder(dividingBy: 480)

        // Kid step
        for i in kids.indices.reversed() {
            stepKid(at: i)
        }

        let state = FBGameState.shared
        if score > state.hiScores[3] { state.setRunHiScore(id: 3, value: score) }
        let overall = state.records.hiScoresOverall.count > 3 ? state.records.hiScoresOverall[3] : 0
        if score > overall { state.setOverallHiScore(id: 3, value: score) }
        if score >= 30 && timer < 30 { timer = 30 /* trophy not ported */ }
    }

    private func stepKid(at i: Int) {
        guard i < kids.count else { return }
        var kid = kids[i]
        if kid.stunned {
            kid.frame += 1
            if (kid.yOffset + kid.ySpeed) > 0 {
                kid.yOffset = 0
                kid.ySpeed = ceil(kid.ySpeed * -0.5)
            }
            kid.yOffset += kid.ySpeed
            kid.ySpeed += 0.5
        } else {
            kid.x += (kid.direction / 4)
        }
        if kid.x < -16 || kid.x > 336 || kid.frame > 60 {
            kids.remove(at: i)
            return
        }
        kids[i] = kid
    }

    private func handleClick(at p: CGPoint) {
        guard !paused, desiredKid != -1 else { return }
        for i in kids.indices.reversed() {
            guard !kids[i].stunned else { continue }
            let kid = kids[i]
            let rect = CGRect(x: kid.x - 8, y: kid.y + kid.yOffset - 8, width: 16, height: 16)
            guard rect.contains(p) else { continue }
            kids[i].stunned = true
            kids[i].ySpeed = -2
            FBAudio.shared.playSFX("sfxBitCrunch")
            let rightKid = (kid.color == desiredKid || kid.color == 3)
            kids[i].rightKid = rightKid
            if !rightKid {
                FBAudio.shared.playSFX("sfxBitFail")
            }
            if kid.color == 3 {
                FBAudio.shared.playSFX("sfxBitBoost")
            }
            let streakBonus = streak >= 5
            if streak == 4 && rightKid {
                FBAudio.shared.playSFX("sfxBitBoost")
            }
            desiredKid = -1
            happy = rightKid
            cooldown = 32 + (32 * (1 - (happy ? 1 : 0)))
            let state = FBGameState.shared
            if kid.color == 3 {
                let delta = 3 + (streakBonus ? 2 : 0)
                score += delta
                state.tokens += delta
                state.addTokensPerMinigame(id: 3, amount: delta)
                streak += 1
            } else if happy {
                let delta = 1 + (streakBonus ? 1 : 0)
                score += delta
                state.tokens += delta
                state.addTokensPerMinigame(id: 3, amount: delta)
                streak += 1
            } else {
                streak = 0
            }
            return
        }
    }

    private func sign(_ v: CGFloat) -> CGFloat { v == 0 ? 0 : (v > 0 ? 1 : -1) }
}
