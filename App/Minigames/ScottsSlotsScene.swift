import UIKit

/// Native Scott's Slots minigame ported from 2.2.3 GML
/// `oMinigame_ScottsSlots_Create_0.gml` / `Draw_0.gml`.
/// Semantics: 3 reels, 5 bet lines, wild icon 5, token bet/spin/payout queue.
final class ScottsSlotsScene: FBScene {
    let title = "Scott's Slots"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private let faceValues = [5, 10, 15, 20, 30, 0]
    private var slots: [[Int]] = [[], [], []]
    private var slotsOffsets: [CGFloat] = [0, 0, 0]
    private var spinTimer: [Int] = [0, 0, 0]
    private var flashTimer = 0
    private var linesToDraw = [false, false, false, false, false]
    private var tokenQueue = 0
    private var totalEarnings = 0
    private var bet = 0
    private var initialized = false

    func update(_ dt: TimeInterval) {
        if !initialized { initializeRun() }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .pointer(let raw, let phase):
            guard phase == .began else { return }
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            handleClick(at: p)
        case .primary, .extra:
            let available = buttonAvailability()
            if available[2] { startSpin() }
            else if available[0] {
                // 2.2.3 oMinigame_ScottsSlots_Draw_0: bet+1 button plays sfxBump.
                FBAudio.shared.playSFX("sfxBump")
                FBGameState.shared.tokens -= 1; bet += 1
            }
        case .secondary:
            let available = buttonAvailability()
            if available[1] {
                // 2.2.3 oMinigame_ScottsSlots_Draw_0: max-bet button plays sfxBump.
                FBAudio.shared.playSFX("sfxBump")
                FBGameState.shared.tokens -= (5 - bet); bet = 5
            } else if available[0] {
                FBAudio.shared.playSFX("sfxBump")
                FBGameState.shared.tokens -= 1; bet += 1
            }
        case .left:
            let available = buttonAvailability()
            if available[0] {
                FBAudio.shared.playSFX("sfxBump")
                FBGameState.shared.tokens -= 1; bet += 1
            }
        case .right:
            let available = buttonAvailability()
            if available[2] { startSpin() }
        case .up, .down, .menu, .systemPause:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if !initialized { initializeRun() }

        let colors: [UIColor] = [
            UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1),
            UIColor(red: 112/255, green: 112/255, blue: 136/255, alpha: 1),
            UIColor(red: 86/255, green: 86/255, blue: 180/255, alpha: 1),
            UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1)
        ]
        FBRenderer.fill(.black, rect: r, context: context)

        FBRenderer.fill(colors[3], rect: CGRect(x: r.origin.x, y: r.origin.y + 16*s, width: 56*s, height: 112*s), context: context)
        FBRenderer.fill(colors[0], rect: CGRect(x: r.origin.x + 56*s, y: r.origin.y + 24*s, width: 96*s, height: 96*s), context: context)
        FBRenderer.fill(colors[3], rect: CGRect(x: r.origin.x + 152*s, y: r.origin.y + 16*s, width: 8*s, height: 112*s), context: context)

        // Bet lines preview
        if bet >= 1 { drawLineNumber(0, in: r, s: s, color: colors[1], context: context) }
        if bet >= 2 { drawLineNumber(1, in: r, s: s, color: colors[1], context: context) }
        if bet >= 3 { drawLineNumber(2, in: r, s: s, color: colors[1], context: context) }
        if bet >= 4 { drawLineNumber(3, in: r, s: s, color: colors[1], context: context) }
        if bet >= 5 { drawLineNumber(4, in: r, s: s, color: colors[1], context: context) }

        // Reels
        for reel in 0..<3 {
            for i in 0..<5 {
                let icon = slots[reel][i]
                let ix = r.origin.x + CGFloat(64 + 32 * reel) * s
                let iy = r.origin.y + (CGFloat(32 * i) + slotsOffsets[reel]) * s
                let img = FBAssets.shared.frame(set: "sSS_Icons", index: icon)
                FBRenderer.draw(img, in: CGRect(x: ix, y: iy, width: 24*s, height: 24*s), context: context)
            }
            if spinTimer[reel] > 0 {
                slotsOffsets[reel] += 2
                if slotsOffsets[reel] >= 32 {
                    let last = slots[reel].removeLast()
                    slots[reel].insert(last, at: 0)
                    slotsOffsets[reel] = 0
                }
                spinTimer[reel] -= 1
                if spinTimer[reel] == 0 { FBAudio.shared.playSFX("sfxBitCrunch") }
                if spinTimer[reel] == 0 && reel == 2 {
                    evaluateSpin()
                }
            }
        }

        let bg = FBAssets.shared.frame(set: "sSS_Background", index: 0)
        FBRenderer.draw(bg, in: CGRect(x: r.origin.x, y: r.origin.y, width: 160*s, height: 144*s), context: context)

        // Face values
        for i in 0..<5 {
            FBRenderer.text("\(faceValues[i])", at: CGPoint(x: r.origin.x + 30*s, y: r.origin.y + CGFloat(7 + 16 * i) * s), size: 7*s, color: colors[3], context: context)
        }

        // Token queue payout (GML drains 1/frame)
        if tokenQueue > 0 {
            let state = FBGameState.shared
            state.tokens += 1
            state.addTokensPerMinigame(id: 10, amount: 1)
            totalEarnings += 1
            tokenQueue -= 1
            FBAudio.shared.playSFX("sfxTally")
            if totalEarnings > state.hiScores[10] { state.setRunHiScore(id: 10, value: totalEarnings) }
            let overall = state.records.hiScoresOverall.count > 10 ? state.records.hiScoresOverall[10] : 0
            if totalEarnings > overall { state.setOverallHiScore(id: 10, value: totalEarnings) }
        }

        FBRenderer.text("$\(totalEarnings)", at: CGPoint(x: r.origin.x + 4*s, y: r.origin.y + 132*s), size: 8*s, color: colors[3], context: context)

        if flashTimer > 0 {
            for l in 0..<5 {
                if linesToDraw[l] && ((flashTimer / 10) % 2 == 0) {
                    drawLineNumber(l, in: r, s: s, color: colors[2], context: context)
                }
            }
            flashTimer -= 1
            if flashTimer == 0 {
                bet = 0
                linesToDraw = [false, false, false, false, false]
            }
        }

        // Buttons (simplified labels; sprites used if available)
        let buttonsAvailable = buttonAvailability()
        drawButton(index: 0, available: buttonsAvailable[0], at: CGRect(x: r.origin.x + 48*s, y: r.origin.y + 128*s, width: 32*s, height: 16*s), label: "BET1", context: context)
        drawButton(index: 1, available: buttonsAvailable[1], at: CGRect(x: r.origin.x + 80*s, y: r.origin.y + 128*s, width: 32*s, height: 16*s), label: "MAX", context: context)
        drawButton(index: 2, available: buttonsAvailable[2], at: CGRect(x: r.origin.x + 112*s, y: r.origin.y + 128*s, width: 32*s, height: 16*s), label: "SPIN", context: context)
    }

    private func initializeRun() {
        let iconAmounts = [15, 12, 10, 8, 4, 5]
        var icons: [Int] = []
        for i in 0..<6 { icons.append(contentsOf: Array(repeating: i, count: iconAmounts[i])) }
        slots = [icons.shuffled(), icons.shuffled(), icons.shuffled()]
        slotsOffsets = [0, 0, 0]
        spinTimer = [0, 0, 0]
        flashTimer = 0
        linesToDraw = [false, false, false, false, false]
        tokenQueue = 0
        totalEarnings = 0
        bet = 0
        initialized = true
    }

    private func evaluateSpin() {
        flashTimer = 60
        linesToDraw = [false, false, false, false, false]
        if bet >= 1 { linesToDraw[0] = checkForMatch(2, 2, 2) }
        if bet >= 2 { linesToDraw[1] = checkForMatch(1, 1, 1) }
        if bet >= 3 { linesToDraw[2] = checkForMatch(3, 3, 3) }
        if bet >= 4 { linesToDraw[3] = checkForMatch(1, 2, 3) }
        if bet >= 5 { linesToDraw[4] = checkForMatch(3, 2, 1) }
        if !linesToDraw.contains(true) { flashTimer = 1 }
    }

    private func checkForMatch(_ a0: Int, _ a1: Int, _ a2: Int) -> Bool {
        let s0 = slots[0][a0], s1 = slots[1][a1], s2 = slots[2][a2]
        let match01 = (s0 == s1) || (s0 == 5 || s1 == 5)
        let match12 = (s1 == s2) || (s1 == 5 || s2 == 5)
        let match02 = (s0 == s2) || (s0 == 5 || s2 == 5)
        guard match01 && match12 && match02 else { return false }
        let earnings = max(faceValues[s0], faceValues[s1], faceValues[s2])
        tokenQueue += earnings
        // 2.2.3 oMinigame_ScottsSlots_Create_0 check_for_match: audio_play_sound(sfxBitCollect,5,false) per line match.
        FBAudio.shared.playSFX("sfxBitCollect")
        return true
    }

    private func buttonAvailability() -> [Bool] {
        let state = FBGameState.shared
        let tokenMinimum = 0 // office oCamera.MinTokens not wired in minigame scene
        let tokens = state.tokens - tokenMinimum
        var b = [true, true, true]
        if tokens <= 0 || bet >= 5 { b[0] = false }
        if tokens < (5 - bet) || bet >= 5 { b[1] = false }
        if (flashTimer > 0 || spinTimer[2] > 0) || bet == 0 { b[2] = false }
        return b
    }

    private func handleClick(at p: CGPoint) {
        let available = buttonAvailability()
        if CGRect(x: 48, y: 128, width: 32, height: 16).contains(p), available[0] {
            // 2.2.3 oMinigame_ScottsSlots_Draw_0: bet+1 button plays sfxBump.
            FBAudio.shared.playSFX("sfxBump")
            FBGameState.shared.tokens -= 1
            bet += 1
        } else if CGRect(x: 80, y: 128, width: 32, height: 16).contains(p), available[1] {
            // 2.2.3 oMinigame_ScottsSlots_Draw_0: max-bet button plays sfxBump.
            FBAudio.shared.playSFX("sfxBump")
            FBGameState.shared.tokens -= (5 - bet)
            bet = 5
        } else if CGRect(x: 112, y: 128, width: 32, height: 16).contains(p), available[2] {
            startSpin()
        }
    }

    private func startSpin() {
        // 2.2.3 oMinigame_ScottsSlots_Draw_0: spin button plays sfxBitDash.
        FBAudio.shared.playSFX("sfxBitDash")
        spinTimer[0] = Int.random(in: 8...16) * 16
        spinTimer[1] = spinTimer[0] + Int.random(in: 5...10) * 16
        spinTimer[2] = spinTimer[1] + Int.random(in: 5...10) * 16
        for i in 0..<3 {
            let head = Array(slots[i].prefix(5))
            let tail = Array(slots[i].dropFirst(5)).shuffled()
            slots[i] = head + tail
        }
    }

    private func drawLineNumber(_ n: Int, in r: CGRect, s: CGFloat, color: UIColor, context: CGContext) {
        let pts: [(CGFloat, CGFloat, CGFloat, CGFloat)]
        switch n {
        case 0: pts = [(51,71,155,71)]
        case 1: pts = [(51,39,155,39)]
        case 2: pts = [(51,103,155,103)]
        case 3: pts = [(51,19,155,123)]
        default: pts = [(51,123,155,19)]
        }
        for (x1,y1,x2,y2) in pts {
            let p1 = CGPoint(x: r.origin.x + x1*s, y: r.origin.y + y1*s)
            let p2 = CGPoint(x: r.origin.x + x2*s, y: r.origin.y + y2*s)
            FBRenderer.fill(color, rect: CGRect(x: p1.x-2*s, y: p1.y-2*s, width: 4*s, height: 4*s), context: context)
            FBRenderer.fill(color, rect: CGRect(x: p2.x-2*s, y: p2.y-2*s, width: 4*s, height: 4*s), context: context)
            context.setStrokeColor(color.cgColor)
            context.setLineWidth(2*s)
            context.move(to: p1); context.addLine(to: p2); context.strokePath()
        }
    }

    private func drawButton(index: Int, available: Bool, at rect: CGRect, label: String, context: CGContext) {
        let bg: UIColor = available ? UIColor(white: 0.3, alpha: 1) : UIColor(white: 0.15, alpha: 1)
        FBRenderer.fill(bg, rect: rect, context: context)
        FBRenderer.text(label, at: CGPoint(x: rect.midX, y: rect.origin.y + 4), size: 7, color: available ? .white : .gray, align: .center, context: context)
    }
}
