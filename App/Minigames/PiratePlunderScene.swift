import UIKit

/// Native Pirate Plunder minigame ported from 2.2.3 GML
/// `oMinigame_PiratePlunder_Create_0.gml` / `Draw_0.gml`.
/// Semantics: Foxy moves between 5 stops; right/left input moves; at chest
/// (pos 4) holding/tapping right plunders gold with timer; at ship (pos 0)
/// deposits gold for tokens/score. Tentacles at 4 lanes kill on hit frame.
/// Simplified: sPiP sprites not in curated manifest (placeholder shapes),
/// right-click hold plunder mapped to repeated right taps/actions, moon/trophy
/// hooks not ported.
final class PiratePlunderScene: FBScene {
    let title = "Pirate Plunder"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private var initializeRunFlag = true
    private var paused = false
    private var camYOffset: CGFloat = 0
    private var frame = 0
    private var tentacleFrame: [Double] = [0, 3.5, 1.25, 1]
    private var tentacleSpeed: [Double] = [1.1, 1.1, 1.1, 1.1]
    private var foxyPosition: Double = 0
    private var foxyCoords: CGPoint = .zero
    private var currentPosition = 0
    private var money = 0
    private var totalMoney = 0
    private var plunderTimer = 0
    private var atStop = true
    private var movementDirection: CGFloat = 1
    private var bufferInput = 0
    private var bufferTimer = 0
    private var killShake: Double = 0
    private var dead = false
    private var deathFrames = 0
    private var curStep = 0

    func update(_ dt: TimeInterval) {}

    func suspend() { paused = true }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
        case .left:
            queueMove(-1)
        case .right, .secondary, .extra:
            queueMove(1)
        case .primary:
            queueMove(-1) // primary defaults to left; pointer gives directional choice
        case .pointer(let raw, let phase):
            guard phase == .began else { return }
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            queueMove(p.x < 80 ? -1 : 1)
        default:
            break
        }
    }

    private func queueMove(_ dir: Int) {
        guard !dead, !paused else { return }
        bufferInput = dir
        bufferTimer = 20
        // Also allow immediate plunder attempt when at chest and pressing right.
        if dir == 1 && currentPosition == 4 && atStop && plunderTimer == 0 && !dead {
            plunder()
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { initializeRun() }

        let texC = UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1)
        let texCLight = UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1)
        FBRenderer.fill(UIColor(red: 20/255, green: 30/255, blue: 60/255, alpha: 1), rect: r, context: context)

        // Background placeholder
        FBRenderer.fill(UIColor(red: 30/255, green: 50/255, blue: 90/255, alpha: 1),
                        rect: CGRect(x: r.origin.x, y: r.origin.y + camYOffset*s, width: 160*s, height: 144*s), context: context)

        stepLogic()

        // Eyes
        var eyeOrigin = CGPoint(x: 108, y: 69)
        for _ in 0..<2 {
            let dx = foxyCoords.x - eyeOrigin.x
            let dy = foxyCoords.y - eyeOrigin.y
            let angle = atan2(dy, dx)
            let ex = round(eyeOrigin.x + cos(angle) * 8)
            let ey = round(eyeOrigin.y + sin(angle) * 8) + camYOffset
            FBRenderer.fill(texCLight, rect: CGRect(x: r.origin.x + (ex-1)*s, y: r.origin.y + (ey-1)*s, width: 2*s, height: 2*s), context: context)
            eyeOrigin = CGPoint(x: 129, y: 76)
        }

        // Tentacles placeholders
        for t in 0..<4 {
            let tentacleSprite = abs(4 - Int(floor(tentacleFrame[t]))) + (t * 5)
            let tx = CGFloat(t * 36)
            let ty = camYOffset + 32
            let h = CGFloat(20 + (tentacleSprite % 5) * 8)
            FBRenderer.fill(UIColor(red: 0.6, green: 0.2, blue: 0.6, alpha: 0.9),
                            rect: CGRect(x: r.origin.x + tx*s, y: r.origin.y + ty*s, width: 24*s, height: h*s), context: context)
        }

        // Foxy placeholder
        let foxColor: UIColor = dead ? .red : .orange
        let fx = foxyCoords.x + CGFloat(round(killShake))
        let fy = foxyCoords.y + camYOffset
        FBRenderer.fill(foxColor, rect: CGRect(x: r.origin.x + (fx-8)*s, y: r.origin.y + (fy-8)*s, width: 16*s, height: 16*s), context: context)

        // HUD
        FBRenderer.text("G:\(money)", at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + (167 + camYOffset)*s), size: 7*s, color: texC, context: context)
        FBRenderer.text("T: \(totalMoney)", at: CGPoint(x: r.origin.x + 158*s, y: r.origin.y + (2 + camYOffset)*s), size: 7*s, color: texC, align: .right, context: context)

        if paused {
            FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("PAUSED", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 69*s), size: 8*s, color: texCLight, align: .center, context: context)
        }
    }

    private func initializeRun() {
        camYOffset = 0
        frame = 0
        tentacleFrame = [0, 3.5, 1.25, 1]
        tentacleSpeed = (0..<4).map { _ in Double.random(in: 1...1.2) }
        foxyPosition = 0
        foxyCoords = .zero
        currentPosition = 0
        money = 0
        totalMoney = 0
        plunderTimer = 0
        atStop = true
        movementDirection = 1
        bufferInput = 0
        bufferTimer = 0
        killShake = 0
        dead = false
        deathFrames = 0
        curStep = 0
        paused = false
        initializeRunFlag = false
    }

    private func plunder() {
        let plunderLength = 20
        money += 1
        plunderTimer = plunderLength
        FBAudio.shared.playSFX("sfxBitPlace")
    }

    private func stepLogic() {
        // GML Draw contains logic; run once per draw tick.
        if (atStop && plunderTimer == 0) && bufferInput != 0 {
            currentPosition += bufferInput
            movementDirection = bufferInput > 0 ? 1 : -1
            bufferInput = 0
            bufferTimer = 0
        }
        if bufferTimer > 0 {
            bufferTimer -= 1
            if bufferTimer == 0 { bufferInput = 0 }
        }

        // Tentacles
        for t in 0..<4 {
            if !(dead || paused) {
                tentacleFrame[t] += tentacleSpeed[t] / 60.0
            }
            if tentacleFrame[t] >= 8 {
                tentacleFrame[t] = 0
                tentacleSpeed[t] = Double.random(in: 1.25...2)
            }
        }

        currentPosition = max(0, min(4, currentPosition))
        let targetPosition: Double
        switch currentPosition {
        case 0: targetPosition = 0
        case 1: targetPosition = 48
        case 2: targetPosition = 112
        case 3: targetPosition = 160
        case 4: targetPosition = 192
        default: targetPosition = 0
        }

        // Kill check
        if !dead {
            let hit = (Int(floor(tentacleFrame[0])) == 4 && abs(foxyPosition - 48) < 12)
                || (Int(floor(tentacleFrame[1])) == 4 && abs(foxyPosition - 112) < 12)
                || (Int(floor(tentacleFrame[2])) == 4 && abs(foxyPosition - 160) < 12)
                || (Int(floor(tentacleFrame[3])) == 4 && abs(foxyPosition - 192) < 12)
            if hit {
                dead = true
                deathFrames = 120
                killShake = 2
                FBAudio.shared.playSFX("sfxBitFail")
            }
        }

        let slowdownMult = 1.6
        atStop = abs(foxyPosition - targetPosition) < 0.5
        let movement = (50.0 * (targetPosition > foxyPosition ? 1.0 : (targetPosition < foxyPosition ? -1.0 : 0.0))) / ((Double(money) * slowdownMult) + 10.0)
        if abs(foxyPosition - targetPosition) < abs(movement) {
            foxyPosition = targetPosition
        } else if !(dead || paused) {
            foxyPosition += movement
        }

        if foxyPosition <= 112 {
            foxyCoords = CGPoint(x: 24, y: 24 + foxyPosition)
        } else {
            foxyCoords = CGPoint(x: (foxyPosition - 112) + 24, y: 136 + ((1 - (112 / max(foxyPosition, 1))) * 64))
        }

        // Deposit at ship
        if currentPosition == 0 && atStop {
            if money > 0 {
                money -= 1
                totalMoney += 1
                let state = FBGameState.shared
                state.addTokensPerMinigame(id: 5, amount: 1)
                if money == 0 {
                    state.tokens += 1
                    // trophy at 80 not ported
                } else {
                    state.tokens += 1 // add_tokens_silently still gives token in GML? add_tokens_silently increments tokens but no sound/popup
                    FBAudio.shared.playSFX("sfxTally")
                }
                if totalMoney > state.hiScores[5] { state.setRunHiScore(id: 5, value: totalMoney) }
                let overall = state.records.hiScoresOverall.count > 5 ? state.records.hiScoresOverall[5] : 0
                if totalMoney > overall { state.setOverallHiScore(id: 5, value: totalMoney) }
            }
        }

        // Plunder at chest: GML uses mouse_check_button(mb_right) held; we allow right action/tap repeat.
        // queueMove already triggers plunder on right press at chest; this handles hold-like repeated action by
        // keeping plunderTimer as the rate limiter when player keeps pressing. No auto-hold on iOS.

        // Foxy sprite/step sound
        var foxySprite = 0
        if !atStop {
            foxySprite = Int(floor(foxyPosition / 8)) % 2
            if curStep != foxySprite {
                if curStep == 0 { FBAudio.shared.playSFX("sfxBitCrunch") }
                curStep = foxySprite
            }
        }
        if foxyPosition > 0 && foxyPosition < 112 { foxySprite += 2 }
        if plunderTimer > 0 { foxySprite = 4 + (Int(floor(Double(plunderTimer) / 10.0)) % 2) }
        if dead { foxySprite = 6 }
        _ = foxySprite // used for sprite selection in full asset version

        if !paused {
            frame += 1
            plunderTimer = max(plunderTimer - 1, 0)
            if (frame % 2) == 1 { killShake *= -0.95 }
            if foxyPosition <= 32 { camYOffset += (0 - camYOffset) / 5 }
            else { camYOffset += (-32 - camYOffset) / 5 }
        }
        deathFrames = max(deathFrames - 1, 0)
        if dead && deathFrames == 0 { initializeRunFlag = true }
    }
}
