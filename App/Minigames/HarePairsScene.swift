import UIKit

/// Native Hare Pairs minigame ported from 2.2.3 GML
/// `oMinigame_HarePairs_Create_0.gml` / `Draw_0.gml`.
/// Semantics: 48-card deck (6 types x8), shuffled; 5x4 visible grid; click two
/// adjacent matching cards to remove them; if no matches remain the run ends.
/// Timer counts while active; lower time is better. Clearing the deck awards
/// tokens (45, or 30 in Endless) and updates hi scores.
final class HarePairsScene: FBScene {
    let title = "Hare Pairs"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private var cardDeck: [Int] = []
    private var cardPositions: [CGPoint] = []
    private var selectedCardPosition = -1
    private var frameCounter = 0
    private var animFrame = 0
    private var blinkFrame = 0
    private var waitForClick = true
    private var dead = false
    private var deathFrames = 0
    private var paused = false
    private var initialized = false

    func update(_ dt: TimeInterval) {
        // GML advances in Draw when !WaitForClick && !Paused; we tick at 60fps.
        guard initialized else { initializeRun(); return }
    }

    func suspend() { paused = true }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
        case .primary, .secondary, .extra, .left, .right, .up, .down:
            if paused { paused = false }
        case .pointer(let raw, let phase):
            guard phase == .began else { return }
            if paused { paused = false; return }
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            handleClick(at: p)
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
        FBRenderer.fill(texC, rect: r, context: context)

        // Bonnie face (simplified placeholder: use sprite if present, else colored block)
        var bonFrame = 0
        if animFrame > blinkFrame {
            let blink = (animFrame - blinkFrame) / 5
            bonFrame = 2 - abs(blink - 2)
            if blink >= 4 { blinkFrame += Int.random(in: 60...240) }
        }
        if dead {
            bonFrame = ((deathFrames / 15) % 2) + 3
            if !cardDeck.isEmpty { bonFrame = ((deathFrames / 30) % 2) + 5 }
        }
        let bonImg = FBAssets.shared.frame(set: "sHP_Bonnie", index: bonFrame)
        FBRenderer.draw(bonImg, in: CGRect(x: r.origin.x + 120*s, y: r.origin.y, width: 40*s, height: 40*s), context: context)

        // Cards
        let visibleCount = min(20, cardDeck.count)
        for i in 0..<visibleCount {
            let cardX = i % 5
            let cardY = i / 5
            var targetX = CGFloat(cardX * 24)
            var targetY = CGFloat(cardY * 32)
            let cur = cardPositions[i]
            if dead && deathFrames > 90 {
                targetX = 184; targetY = 176
            }
            let nx = cur.x + ((targetX - cur.x) / 5)
            let ny = cur.y + ((targetY - cur.y) / 5)
            cardPositions[i] = CGPoint(x: nx, y: ny)
            let selectedBlink = (selectedCardPosition == i) && ((frameCounter / 10) % 2 != 0)
            if !selectedBlink {
                let cardValue = cardDeck[i]
                let img = FBAssets.shared.frame(set: "sHP_Cards", index: cardValue)
                FBRenderer.draw(img, in: CGRect(x: r.origin.x + nx*s, y: r.origin.y + ny*s, width: 24*s, height: 32*s), context: context)
            }
        }

        if dead {
            waitForClick = true
            if deathFrames == 120 { initializeRun() }
            deathFrames += 1
        }

        // Bottom bar
        FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 128*s, width: 160*s, height: 16*s), context: context)
        FBRenderer.text(formatAsTimer(Double(frameCounter) / 60.0), at: CGPoint(x: r.origin.x + 156*s, y: r.origin.y + 132*s), size: 8*s, color: texCLight, align: .right, context: context)
        let remaining = max(0, cardDeck.count - 20)
        FBRenderer.text("Deck: \(remaining)", at: CGPoint(x: r.origin.x + 4*s, y: r.origin.y + 132*s), size: 8*s, color: texCLight, context: context)

        if !waitForClick && !paused && !dead {
            frameCounter += 1
        }
        animFrame += 1
    }

    private func initializeRun() {
        cardDeck = []
        cardPositions = []
        for i in 0..<48 {
            cardDeck.append(i % 6)
            cardPositions.append(CGPoint(x: 184, y: 176))
        }
        cardDeck.shuffle()
        selectedCardPosition = -1
        frameCounter = 0
        animFrame = 0
        blinkFrame = Int.random(in: 60...120)
        waitForClick = true
        dead = false
        deathFrames = 0
        paused = false
        initialized = true
    }

    private func handleClick(at p: CGPoint) {
        guard !dead, !paused else { return }
        let visibleCount = min(20, cardDeck.count)
        for i in 0..<visibleCount {
            let cur = cardPositions[i]
            let rect = CGRect(x: cur.x, y: cur.y, width: 24, height: 32)
            guard rect.contains(p) else { continue }
            let cardValue = cardDeck[i]
            if selectedCardPosition == -1 {
                selectedCardPosition = i
                waitForClick = false
                FBAudio.shared.playSFX("sfxBitCrunch")
            } else if cardValue == cardDeck[selectedCardPosition]
                        && distance(cardIndex: i, selectedCardPosition) < 2
                        && selectedCardPosition != i {
                // Match - mirror GML delete order
                let sel = selectedCardPosition
                if sel < i {
                    cardDeck.remove(at: i); cardPositions.remove(at: i)
                    cardDeck.remove(at: sel); cardPositions.remove(at: sel)
                } else {
                    cardDeck.remove(at: sel); cardPositions.remove(at: sel)
                    cardDeck.remove(at: i); cardPositions.remove(at: i)
                }
                selectedCardPosition = -1
                waitForClick = false
                FBAudio.shared.playSFX("sfxBitPlace")
                resolvePostMatch()
            } else {
                selectedCardPosition = i
                FBAudio.shared.playSFX("sfxBitCrunch")
            }
            return
        }
    }

    private func resolvePostMatch() {
        var matchExists = false
        for c in 0..<cardDeck.count {
            if checkForMatches(c) { matchExists = true; break }
        }
        guard !matchExists else { return }
        dead = true
        if cardDeck.isEmpty {
            // GML: add_tokens((global.Night == "Endless") ? 30 : 45); global.TokensPerMinigame[4] += 45
            let state = FBGameState.shared
            let award: Int; if case .mode(let m) = state.night, m == "Endless" { award = 30 } else { award = 45 }
            state.tokens += award
            if state.records.tokensPerMinigame.count > 4 { state.addTokensPerMinigame(id: 4, amount: 45) }
            deathFrames = 60
            let seconds = frameCounter / 60
            if seconds < state.hiScores[4] { state.setRunHiScore(id: 4, value: seconds) }
            let overall = Double(frameCounter) / 60.0
            let currentOverall = state.records.hiScoresOverall.count > 4 ? state.records.hiScoresOverall[4] : 0
            if currentOverall == 0 || overall < Double(currentOverall) { state.setOverallHiScore(id: 4, value: Int(ceil(overall))) }
        } else {
            // 2.2.3 oMinigame_HarePairs_Draw_0: unsolvable board loses with sfxBitFail.
            FBAudio.shared.playSFX("sfxBitFail")
            deathFrames = 0
        }
    }

    private func checkForMatches(_ arg0: Int) -> Bool {
        let cardX = arg0 % 5
        let cardY = arg0 / 5
        for d in stride(from: 0, to: 360, by: 45) {
            let rad = Double(d) * .pi / 180.0
            let testX = cardX + Int(round(cos(rad)))
            let testY = cardY + Int(round(-sin(rad))) // GML lengthdir_y(1,d) = -sin(degtorad(d))
            guard testX >= 0, testX < 5, testY >= 0, testY < 4 else { continue }
            let testID = testY * 5 + testX
            guard testID >= 0, testID < cardDeck.count else { continue }
            if cardDeck[arg0] == cardDeck[testID] { return true }
        }
        return false
    }

    private func distance(cardIndex a: Int, _ b: Int) -> Double {
        let ax = Double(a % 5), ay = Double(a / 5)
        let bx = Double(b % 5), by = Double(b / 5)
        return hypot(ax - bx, ay - by)
    }

    private func formatAsTimer(_ seconds: Double) -> String {
        let total = max(0, Int(seconds))
        let m = total / 60
        let sec = total % 60
        return String(format: "%d:%02d", m, sec)
    }
}
