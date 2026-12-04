import UIKit

/// Native Mangle Tangle Mania minigame ported from 2.2.3 GML
/// `oMinigame_MangleTangleMania_Create/Draw/Other_10/CleanUp.gml`.
/// Semantics: snake-like Mangle on 20x16 playfield; directional input queued;
/// eating gear increases length by 2, score, tokens, multiplier every 20 length;
/// self/wall collision kills and resets after 180 frames. Mouse-outside pauses
/// (Other_10) approximated by explicit pause/unpause tap.
/// Simplified: sMMM sprites not in curated manifest (placeholder shapes/colors),
/// moon/trophy hooks not ported.
final class MangleTangleManiaScene: FBScene {
    let title = "Mangle Tangle Mania"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Piece {
        var x: Int
        var y: Int
        var dir: Int   // TravelDirection/90
        var turn: Int  // -1,0,1
    }

    private var initializeRunFlag = true
    private var waitForClick = true
    private var dead = false
    private var deathFrames = 0
    private var bonusFrames = 0
    private var multiplier = 1
    private var spawnInDelay = 1
    private var mangleX = 10
    private var mangleY = 4
    private var travelDirection = 270
    private var frame = 0
    private var cycleFrames = 8
    private var length = 0
    private var pieces: [Piece] = Array(repeating: Piece(x: 10, y: 4, dir: -1, turn: 0), count: 256)
    private var appleX = 10
    private var appleY = 8
    private var controlQueue: [Int] = []

    func update(_ dt: TimeInterval) {}

    func suspend() { waitForClick = true }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            waitForClick.toggle()
        case .up: enqueue(90)
        case .left: enqueue(180)
        case .down: enqueue(270)
        case .right: enqueue(0)
        case .primary, .extra:
            if waitForClick && spawnInDelay == 0 { waitForClick = false }
        case .pointer(_, let phase):
            guard phase == .began else { return }
            if waitForClick && spawnInDelay == 0 { waitForClick = false }
        default:
            break
        }
    }

    private func enqueue(_ dir: Int) {
        guard !waitForClick, !dead else { return }
        controlQueue.append(dir)
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { initializeRun() }

        let texC = UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1)
        let texCLight = UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1)
        FBRenderer.fill(UIColor.black, rect: r, context: context)
        FBRenderer.fill(UIColor(red: 20/255, green: 60/255, blue: 30/255, alpha: 1), rect: r, context: context)

        let speed = 1.0 / Double(cycleFrames)
        if frame == 0 && !waitForClick {
            tickGridStep()
        }

        // HUD
        var headerText = "Pieces: \(length / 2)"
        if bonusFrames > 0 {
            bonusFrames -= 1
            headerText = "MULTI \(multiplier)X!"
        }
        FBRenderer.text(headerText, at: CGPoint(x: r.origin.x + 2*s, y: r.origin.y + 4*s), size: 7*s, color: texCLight, context: context)

        drawGame(in: context, origin: r.origin, scale: s, texC: texC, texCLight: texCLight)

        if !(dead || waitForClick) {
            advanceHead(speed: speed)
            frame = (frame + 1) % cycleFrames
        } else if dead {
            deathFrames -= 1
            if deathFrames == 0 { dead = false; initializeRunFlag = true }
        }
        if spawnInDelay > 0 { spawnInDelay -= 1 }

        if waitForClick {
            FBRenderer.fill(texC, rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("CLICK TO UNPAUSE", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 69*s), size: 7*s, color: texCLight, align: .center, context: context)
        }
    }

    private var mangleXF: Double = 10
    private var mangleYF: Double = 4

    private func initializeRun() {
        mangleX = 10; mangleY = 4
        mangleXF = 10; mangleYF = 4
        travelDirection = 270
        frame = 0
        cycleFrames = 8
        multiplier = 1
        length = 0
        pieces = Array(repeating: Piece(x: 10, y: 4, dir: -1, turn: 0), count: 256)
        for i in 0..<256 { pieces[i] = Piece(x: mangleX, y: mangleY - i, dir: -1, turn: 0) }
        appleX = 10; appleY = 8
        controlQueue.removeAll()
        dead = false
        deathFrames = 0
        waitForClick = true
        spawnInDelay = 1
        bonusFrames = 0
        initializeRunFlag = false
    }

    private func tickGridStep() {
        var turn = 0
        if !controlQueue.isEmpty {
            let inputDir = controlQueue.removeFirst()
            let diff = angleDifference(inputDir, travelDirection)
            if abs(diff) == 90 {
                travelDirection += diff
                FBAudio.shared.playSFX("sfxBitPlace")
                turn = diff
            }
            travelDirection = ((travelDirection % 360) + 360) % 360
        }
        var i = length + 5
        while i > 0 {
            pieces[i] = pieces[i - 1]
            i -= 1
        }
        pieces[0] = Piece(x: mangleX, y: mangleY, dir: travelDirection / 90, turn: turn / 90)

        if mangleX == appleX && mangleY == appleY {
            let state = FBGameState.shared
            state.tokens += multiplier
            state.addTokensPerMinigame(id: 8, amount: multiplier)
            length += 2
            let score = length / 2
            if score > state.hiScores[8] { state.setRunHiScore(id: 8, value: score) }
            let overall = state.records.hiScoresOverall.count > 8 ? state.records.hiScoresOverall[8] : 0
            if score > overall { state.setOverallHiScore(id: 8, value: score) }
            if (length % 20) == 0 {
                FBAudio.shared.playSFX("sfxBitBoost")
                bonusFrames = 120
                multiplier += 1
            }
            appleX = Int.random(in: 2...17)
            appleY = Int.random(in: 0...15)
            while touchingMangle(x: appleX, y: appleY, includeHead: true) {
                appleX = Int.random(in: 2...17)
                appleY = Int.random(in: 0...15)
            }
            FBAudio.shared.playSFX("sfxBitCrunch")
        }
        FBAudio.shared.playSFX("sfxBump")
    }

    private func advanceHead(speed: Double) {
        let rad = Double(travelDirection) * .pi / 180.0
        mangleXF += cos(rad) * speed
        mangleYF += -sin(rad) * speed // GML lengthdir_y is -sin in screen coords? Wait - lengthdir_x uses cos, lengthdir_y uses -sin in GML.
        // Actually GML: lengthdir_x(len,dir)=len*cos(degtorad(dir)), lengthdir_y(len,dir)=-len*sin(degtorad(dir)) in math terms gives screen Y up, but GML y increases downward so lengthdir_y returns -len*sin which means dir 90 (up) gives -len. Yes.
        mangleX = Int(round(mangleXF))
        mangleY = Int(round(mangleYF))

        if (touchingMangle(x: mangleX, y: mangleY, includeHead: false) || mangleX >= 18 || mangleX <= 1 || mangleY >= 16 || mangleY <= -1) && !dead {
            FBAudio.shared.playSFX("sfxBitExplosion")
            dead = true
            deathFrames = 180
        }
    }

    private func drawGame(in context: CGContext, origin: CGPoint, scale s: CGFloat, texC: UIColor, texCLight: UIColor) {
        // Gear/apple
        let ax = origin.x + (CGFloat(appleX) * 8 + 4) * s
        let ay = origin.y + (CGFloat(appleY) * 8 + 20) * s
        FBRenderer.fill(.yellow, rect: CGRect(x: ax - 3*s, y: ay - 3*s, width: 6*s, height: 6*s), context: context)

        // Body
        var i = length - 1
        while i >= 0 {
            let p = pieces[i]
            let px = origin.x + (CGFloat(p.x) * 8 + 4) * s
            let py = origin.y + (CGFloat(p.y) * 8 + 20) * s
            let color: UIColor = p.turn != 0 ? .orange : .red
            FBRenderer.fill(color, rect: CGRect(x: px - 3*s, y: py - 3*s, width: 6*s, height: 6*s), context: context)
            i -= 1
        }
        // Head
        let hx = origin.x + (CGFloat(mangleXF) * 8 + 4) * s
        let hy = origin.y + (CGFloat(mangleYF) * 8 + 16) * s
        FBRenderer.fill(.white, rect: CGRect(x: hx - 4*s, y: hy - 4*s, width: 8*s, height: 8*s), context: context)
    }

    private func touchingMangle(x: Int, y: Int, includeHead: Bool) -> Bool {
        var i = length - 1
        while i >= 0 {
            if !includeHead && i == 0 { return false }
            if pieces[i].x == x && pieces[i].y == y { return true }
            i -= 1
        }
        return false
    }

    private func angleDifference(_ a: Int, _ b: Int) -> Int {
        var diff = ((a - b) % 360 + 360) % 360
        if diff > 180 { diff -= 360 }
        return diff
    }
}
