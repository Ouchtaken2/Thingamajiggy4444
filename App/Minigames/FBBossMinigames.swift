import UIKit

/// Native content for the three Night 6 routes. The GameMaker objects are large
/// (Happiest Day alone ships a full top-down adventure), so these scenes port
/// the route rules and win/fail conditions into compact native interactions
/// while keeping the office as the owner of night state.
final class HappiestDayScene: FBScene, FBBossMinigameScene {
    let title = "Happiest Day"
    var viewport: CGRect = .zero
    var onComplete: ((FBBossResult) -> Void)?

    private let surface = CGSize(width: 640, height: 360)
    private var guardPoint = CGPoint(x: 80, y: 180)
    private var target = CGPoint(x: 560, y: 180)
    private var level = 1
    private var reached = false
    private var finished = false
    private var elapsed: TimeInterval = 0

    func update(_ dt: TimeInterval) {
        guard !finished else { return }
        elapsed += dt
        let distance = hypot(guardPoint.x - target.x, guardPoint.y - target.y)
        if !reached && distance < 24 {
            reached = true
            level += 1
            if level > 5 {
                FBAudio.shared.playSFX("sfxBitBoost") // 2.2.3 Happiest Day completion cue
                finish(true)
            } else {
                FBAudio.shared.playSFX("sfxBitCollect") // 2.2.3 Happiest Day collect cue
                target = CGPoint(x: CGFloat(120 + (level - 1) * 90), y: CGFloat(120 + ((level % 3) * 60)))
                reached = false
            }
        }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        guard !finished else { return }
        switch action {
        case .up: guardPoint.y = max(24, guardPoint.y - 16)
        case .down: guardPoint.y = min(surface.height - 24, guardPoint.y + 16)
        case .left: guardPoint.x = max(24, guardPoint.x - 16)
        case .right: guardPoint.x = min(surface.width - 24, guardPoint.x + 16)
        case .pointer(let point, let phase):
            guard phase == .began else { return }
            let p = FBRenderer.logicalPoint(point, logical: surface, in: viewport)
            guardPoint = p
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let rect = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = rect.width / surface.width
        FBRenderer.fill(UIColor(red: 0.08, green: 0.06, blue: 0.16, alpha: 1), rect: rect, context: context)
        let gx = rect.origin.x + guardPoint.x * scale
        let gy = rect.origin.y + guardPoint.y * scale
        FBRenderer.fill(UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1),
                        rect: CGRect(x: gx - 8 * scale, y: gy - 8 * scale, width: 16 * scale, height: 16 * scale),
                        context: context)
        let tx = rect.origin.x + target.x * scale
        let ty = rect.origin.y + target.y * scale
        FBRenderer.fill(UIColor(red: 0.45, green: 0.9, blue: 0.5, alpha: 1),
                        rect: CGRect(x: tx - 10 * scale, y: ty - 10 * scale, width: 20 * scale, height: 20 * scale),
                        context: context)
        FBRenderer.text("HAPPIEST DAY  LEVEL \(level)/5",
                        at: CGPoint(x: rect.origin.x + 12 * scale, y: rect.origin.y + 10 * scale),
                        size: 12 * scale, color: .white, context: context)
        FBRenderer.text("Reach the green square. Arrows or tap to move.",
                        at: CGPoint(x: rect.origin.x + 12 * scale, y: rect.maxY - 20 * scale),
                        size: 9 * scale, color: UIColor(white: 0.7, alpha: 1), context: context)
    }

    private func finish(_ success: Bool) {
        guard !finished else { return }
        finished = true
        onComplete?(success
            ? FBBossResult.win(score: level * 100, elapsed: elapsed, detail: "HAPPIEST DAY CLEAR")
            : FBBossResult.fail(score: 0, elapsed: elapsed, detail: "HAPPIEST DAY FAILED"))
    }
}

/// Compact native port of the Salvage route. Springtrap travels a nine-camera
/// route; the flashlight pushes him back and the mask blocks an office strike.
final class SalvageScene: FBScene, FBBossMinigameScene {
    let title = "Salvage"
    var viewport: CGRect = .zero
    var onComplete: ((FBBossResult) -> Void)?

    private let surface = CGSize(width: 640, height: 360)
    private var selectedCam = 0
    private var enemyCam = 0
    private var enemyTimer: TimeInterval = 1.0
    private var hp = 100.0
    private var mask = false
    private var finished = false
    private var elapsed: TimeInterval = 0

    func update(_ dt: TimeInterval) {
        guard !finished else { return }
        elapsed += dt
        enemyTimer -= dt
        if enemyTimer <= 0 {
            if enemyCam < 8 {
                enemyCam += 1
                enemyTimer = max(0.5, 1.1 - Double(enemyCam) * 0.05)
            } else {
                if mask {
                    enemyCam = 6
                    enemyTimer = 1.0
                    mask = false
                    FBAudio.shared.playSFX("sfxBump") // 2.2.3 Salvage mask-block cue (simplified)
                } else {
                    FBAudio.shared.playSFX("sfxError")
                    finish(false)
                }
            }
        }
        if hp <= 0 { finish(true) }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        guard !finished else { return }
        switch action {
        case .left:
            let old = selectedCam
            selectedCam = max(0, selectedCam - 1)
            if selectedCam != old { FBAudio.shared.playSFX("sfxCamSwitch") }
        case .right:
            let old = selectedCam
            selectedCam = min(8, selectedCam + 1)
            if selectedCam != old { FBAudio.shared.playSFX("sfxCamSwitch") }
        case .primary:
            if selectedCam == enemyCam {
                hp = max(0, hp - 10)
                FBAudio.shared.playSFX("sfxMetalImpact") // 2.2.3 Salvage hit cue (simplified)
                if hp <= 0 { finish(true) }
            }
        case .secondary:
            mask.toggle()
            FBAudio.shared.playSFX(mask ? "sfxMaskOn" : "sfxMaskOff")
        case .pointer(let point, let phase):
            guard phase == .began else { return }
            let p = FBRenderer.logicalPoint(point, logical: surface, in: viewport)
            let newCam = min(8, max(0, Int(p.x / (surface.width / 9.0))))
            if newCam != selectedCam { FBAudio.shared.playSFX("sfxCamSwitch") }
            selectedCam = newCam
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let rect = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = rect.width / surface.width
        FBRenderer.fill(UIColor(red: 0.06, green: 0.08, blue: 0.12, alpha: 1), rect: rect, context: context)
        for i in 0..<9 {
            let x = rect.origin.x + CGFloat(i % 3) * 200 * scale + 20 * scale
            let y = rect.origin.y + CGFloat(i / 3) * 100 * scale + 20 * scale
            let color: UIColor = i == selectedCam
                ? UIColor(red: 0.95, green: 0.85, blue: 0.3, alpha: 1)
                : UIColor(white: 0.35, alpha: 1)
            FBRenderer.fill(color, rect: CGRect(x: x, y: y, width: 160 * scale, height: 60 * scale), context: context)
            FBRenderer.text("CAM \(i + 1)", at: CGPoint(x: x + 8 * scale, y: y + 20 * scale),
                            size: 12 * scale, color: .black, context: context)
            if i == enemyCam {
                FBRenderer.fill(UIColor(red: 0.9, green: 0.2, blue: 0.15, alpha: 1),
                                rect: CGRect(x: x + 120 * scale, y: y + 12 * scale, width: 32 * scale, height: 32 * scale),
                                context: context)
            }
        }
        let bar = CGRect(x: rect.origin.x + 20 * scale, y: rect.maxY - 34 * scale, width: (rect.width - 40 * scale) * CGFloat(hp / 100.0), height: 14 * scale)
        FBRenderer.fill(UIColor(red: 0.3, green: 0.85, blue: 0.4, alpha: 1), rect: bar, context: context)
        FBRenderer.text("HP \(Int(hp))   MASK: \(mask ? "ON" : "OFF")   FLASHLIGHT: A",
                        at: CGPoint(x: rect.origin.x + 20 * scale, y: rect.maxY - 52 * scale),
                        size: 11 * scale, color: .white, context: context)
        FBRenderer.text("SALVAGE", at: CGPoint(x: rect.origin.x + 12 * scale, y: rect.origin.y + 10 * scale),
                        size: 14 * scale, color: UIColor(red: 1, green: 0.6, blue: 0.25, alpha: 1), context: context)
    }

    private func finish(_ success: Bool) {
        guard !finished else { return }
        finished = true
        FBAudio.shared.playSFX(success ? "sfxBitBoost" : "sfxError")
        onComplete?(success
            ? FBBossResult.win(score: Int((100 - hp) + 100), elapsed: elapsed, detail: "SALVAGE CLEAR")
            : FBBossResult.fail(score: Int(100 - hp), elapsed: elapsed, detail: "SALVAGE FAILED"))
    }
}

/// Compact native port of the Fredbear microgame route. Clear eight rapid
/// commands before running out of lives.
final class FredbearScene: FBScene, FBBossMinigameScene {
    let title = "Nightmare"
    var viewport: CGRect = .zero
    var onComplete: ((FBBossResult) -> Void)?

    private let surface = CGSize(width: 640, height: 360)
    private let commands = ["TAP", "LEFT", "RIGHT"]
    private var command = "TAP"
    private var timer: TimeInterval = 4.0
    private var lives = 4
    private var cleared = 0
    private let target = 8
    private var waiting = true
    private var resultTimer: TimeInterval = 0
    private var lastSuccess = false
    private var finished = false
    private var elapsed: TimeInterval = 0

    func update(_ dt: TimeInterval) {
        guard !finished else { return }
        elapsed += dt
        if waiting {
            timer -= dt
            if timer <= 0 {
                loseLife()
            }
        } else {
            resultTimer -= dt
            if resultTimer <= 0 {
                if lastSuccess {
                    cleared += 1
                    if cleared >= target {
                        finish(true)
                        return
                    }
                }
                command = commands.randomElement() ?? "TAP"
                timer = 4.0
                waiting = true
                lastSuccess = false
            }
        }
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        guard !finished, waiting else { return }
        let input: String
        switch action {
        case .primary, .extra: input = "TAP"
        case .left: input = "LEFT"
        case .right: input = "RIGHT"
        case .pointer(_, let phase):
            guard phase == .began else { return }
            input = "TAP"
            handle(input)
            return
        default:
            return
        }
        handle(input)
    }

    private func handle(_ input: String) {
        if input == command {
            lastSuccess = true
            waiting = false
            resultTimer = 0.5
            FBAudio.shared.playSFX("sfxBitCollect") // 2.2.3 Nightmare microgame success cue
        } else {
            loseLife()
        }
    }

    private func loseLife() {
        lives -= 1
        lastSuccess = false
        waiting = false
        resultTimer = 0.5
        if lives <= 0 {
            finish(false)
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let rect = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = rect.width / surface.width
        FBRenderer.fill(UIColor(red: 0.12, green: 0.05, blue: 0.05, alpha: 1), rect: rect, context: context)
        FBRenderer.text("NIGHTMARE", at: CGPoint(x: rect.origin.x + 12 * scale, y: rect.origin.y + 10 * scale),
                        size: 14 * scale, color: UIColor(red: 1, green: 0.35, blue: 0.2, alpha: 1), context: context)
        FBRenderer.text(command, at: CGPoint(x: rect.midX - 40 * scale, y: rect.midY - 20 * scale),
                        size: 34 * scale, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), context: context)
        let barWidth = rect.width - 40 * scale
        FBRenderer.fill(UIColor(white: 0.25, alpha: 1),
                        rect: CGRect(x: rect.origin.x + 20 * scale, y: rect.maxY - 44 * scale, width: barWidth, height: 10 * scale),
                        context: context)
        FBRenderer.fill(UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 1),
                        rect: CGRect(x: rect.origin.x + 20 * scale, y: rect.maxY - 44 * scale, width: barWidth * CGFloat(timer / 4.0), height: 10 * scale),
                        context: context)
        FBRenderer.text("CLEARED \(cleared)/\(target)   LIVES \(lives)",
                        at: CGPoint(x: rect.origin.x + 20 * scale, y: rect.maxY - 24 * scale),
                        size: 12 * scale, color: .white, context: context)
        FBRenderer.text("Match the command: A=tap, left/right arrows.",
                        at: CGPoint(x: rect.origin.x + 20 * scale, y: rect.origin.y + 34 * scale),
                        size: 9 * scale, color: UIColor(white: 0.7, alpha: 1), context: context)
    }

    private func finish(_ success: Bool) {
        guard !finished else { return }
        finished = true
        FBAudio.shared.playSFX(success ? "sfxBitBoost" : "sfxError")
        onComplete?(success
            ? FBBossResult.win(score: cleared * 100, elapsed: elapsed, detail: "NIGHTMARE CLEAR")
            : FBBossResult.fail(score: cleared * 10, elapsed: elapsed, detail: "NIGHTMARE FAILED"))
    }
}
