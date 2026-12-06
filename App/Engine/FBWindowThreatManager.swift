import Foundation

/// Ports a window-based animatronic group:
/// - Candy (44): appears at the window after a countdown; the mask must be on
///   while she is visible.
/// - Jack-O-Chica (48): walks past the window and heats the building when her
///   jack-o-lantern looks at the player without the mask.
/// - Mr Hugs (58): crosses the window and must be clicked before he reaches
///   the other side.
final class FBWindowThreatManager {
    static let candyID = 44
    static let jackOChicaID = 48
    static let mrHugsID = 58

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]

    // MARK: Candy

    final class Candy {
        var mode = 2
        var position: Double = 0
        var speed: Double = 0
        var frame: Double = 0
        var waitTime: Double = 999
        var jumped = false
    }

    // MARK: Jack-O-Chica

    final class JackOChica {
        var reset = true
        var waitTime: Double = 999
        var frame: Double = 0
        var curHeadB: Double = 0
        var curSpeedHeadB: Double = 0
        var headTurned = false
        var headTurning = false
        var killTimer: Double = 0
        var jumped = false
    }

    // MARK: Mr Hugs

    final class MrHugs {
        var attacking = false
        var windowPosition: Double = 0
        var speed: Double = 0
        var hp: Int = 0
        var angleSpeed: Double = 0
        var angle: Double = 0
        var yOffset: Double = 0
        var ySpeed: Double = 0
        var attackFrame: Double = 0
        var framesWaiting: Double = 0
        var direction: Double = -1
        var waitTime: Double = 0
        var jumped = false
    }

    private let candy = Candy()
    private let jack = JackOChica()
    private let mrHugs = MrHugs()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        levels = [:]

        candy.mode = 2
        candy.position = 0
        candy.speed = 0
        candy.frame = 0
        candy.waitTime = 999
        candy.jumped = false

        jack.reset = true
        jack.waitTime = 999
        jack.frame = 0
        jack.curHeadB = 0
        jack.curSpeedHeadB = 0
        jack.headTurned = false
        jack.headTurning = false
        jack.killTimer = 0
        jack.jumped = false

        mrHugs.attacking = false
        mrHugs.windowPosition = 0
        mrHugs.framesWaiting = 0
        mrHugs.jumped = false
        FBAudio.shared.stopSFX("sfxMrHugsApproach")
        FBAudio.shared.stopSFX("sfxClockTickdown")
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        level(for: Self.candyID) > 0 || level(for: Self.jackOChicaID) > 0
            || level(for: Self.mrHugsID) > 0
    }

    // MARK: Update

    func update(dt: TimeInterval, hour: Int, maskDown: Bool) {
        if hour != appliedHour {
            appliedHour = hour
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        }

        updateCandy(dt: dt, maskDown: maskDown)
        updateJack(dt: dt, maskDown: maskDown)
        updateMrHugs(dt: dt, maskDown: maskDown)
    }

    // MARK: Candy

    private func updateCandy(dt: TimeInterval, maskDown: Bool) {
        let ai = Double(level(for: Self.candyID))
        guard ai > 0 else {
            candy.mode = 2
            candy.waitTime = 999
            FBAudio.shared.stopSFX("sfxClockTickdown")
            return
        }
        if candy.jumped { return }

        let frames = dt * 60.0
        let waitMax = ceil(lerp(90, 30, ai / 20.0))
        candy.waitTime = min(candy.waitTime, waitMax)
        candy.waitTime -= dt

        switch candy.mode {
        case 0:
            candy.position += candy.speed * frames
            candy.speed += 0.005 * frames
            if candy.position >= 1 {
                candy.mode = 1
            }
        case 1:
            candy.speed = lerp(candy.speed, (1 - candy.position) * 0.8, 0.25)
            candy.frame += frames
            if candy.frame >= 60 {
                candy.speed = 0.02
                candy.mode = 2
                candy.frame = 0
                candy.waitTime = waitMax
            }
        default:
            candy.speed -= 0.003 * frames
            candy.frame = 0
            // 2.2.3 oCandy_Step_0: countdown sound in last 10s.
            if candy.waitTime <= 10 {
                FBAudio.shared.playLoopedSFX("sfxClockTickdown")
            }
            if candy.waitTime <= 0 {
                candy.speed = 0.05
                candy.mode = 0
                FBAudio.shared.stopSFX("sfxClockTickdown")
                // 2.2.3 oCandy_Step_0: SOUND_Appear on pop-out.
                FBAudio.shared.playSFX("sfxWindowScare")
            }
        }
        candy.position += candy.speed * frames
        candy.position = max(0, candy.position)

        if candy.mode != 2 && !maskDown {
            candy.jumped = true
            FBAudio.shared.playSFX("sfxWindowScare")
            onJumpscare?(Self.candyID)
        }
    }

    // MARK: Jack-O-Chica

    private func updateJack(dt: TimeInterval, maskDown: Bool) {
        let ai = Double(level(for: Self.jackOChicaID))
        guard ai > 0 else {
            jack.reset = true
            jack.waitTime = 999
            FBAudio.shared.stopSFX("sfxBurning")
            return
        }
        if jack.jumped { return }

        if jack.reset {
            jack.waitTime = lerp(52, 32, ai / 20.0) * Double.random(in: 0.8...1.2)
            jack.reset = false
            jack.frame = 0
            jack.curHeadB = 0
            jack.curSpeedHeadB = 0
            jack.headTurned = false
            jack.headTurning = false
            jack.killTimer = 0
            FBAudio.shared.stopSFX("sfxBurning")
        }

        if jack.waitTime > 0 {
            jack.waitTime -= dt
            FBAudio.shared.stopSFX("sfxBurning")
            return
        }

        let prevFrame = jack.frame
        jack.frame += dt * 60.0
        // 2.2.3 oJackOChica_Step_0: burning loop while active.
        FBAudio.shared.playLoopedSFX("sfxBurning")
        let turnA = round(300.0 - ai * 2.0)
        let turnB = round(420.0 + ai * 2.0)
        if (prevFrame < turnA && jack.frame >= turnA) || (prevFrame < turnB && jack.frame >= turnB) {
            if jack.headTurned {
                jack.curSpeedHeadB = 6
            } else {
                jack.curSpeedHeadB = -6
            }
            jack.headTurning = true
            // 2.2.3 oJackOChica_Step_0: SOUND_HeadTurn=sfxFireImpact
            FBAudio.shared.playSFX("sfxFireImpact")
        }
        // 2.2.3 oJackOChica_Step_0: footstep at (Frame % 60) == 45.
        let prevStep = Int(floor(prevFrame)) % 60
        let curStep = Int(floor(jack.frame)) % 60
        if prevStep < 45 && curStep >= 45 {
            FBAudio.shared.playSFX("sfxPlantFootstep")
            FBAudio.shared.playSFX("sfxMetalFootstep")
        }
        if jack.headTurning {
            if jack.curSpeedHeadB > 0 && !jack.headTurned {
                jack.headTurned = true
                jack.headTurning = false
            }
            if jack.curSpeedHeadB < 0 && jack.headTurned {
                jack.headTurned = false
                jack.headTurning = false
            }
        }
        jack.curSpeedHeadB = lerp(jack.curSpeedHeadB, (0 - jack.curHeadB) * 0.95, 0.1)
        jack.curHeadB += jack.curSpeedHeadB

        let raiseTemp = jack.headTurned && !maskDown
        if raiseTemp {
            jack.killTimer += dt
            state.temperature += lerp(10, 20, ai / 20.0) * dt
        }
        if !jack.headTurned {
            jack.killTimer = 0
        }
        state.temperature = max(-40, min(40, state.temperature))

        if jack.killTimer > 2 || (state.temperature >= 39 && raiseTemp) {
            jack.jumped = true
            FBAudio.shared.stopSFX("sfxBurning")
            onJumpscare?(Self.jackOChicaID)
        }
        if jack.frame > 680 {
            jack.reset = true
        }
    }

    // MARK: Mr Hugs

    private func updateMrHugs(dt: TimeInterval, maskDown: Bool) {
        let ai = Double(level(for: Self.mrHugsID))
        guard ai > 0 else {
            if mrHugs.attacking { FBAudio.shared.stopSFX("sfxMrHugsApproach") }
            mrHugs.attacking = false
            mrHugs.framesWaiting = 0
            return
        }
        if mrHugs.jumped { return }

        mrHugs.framesWaiting += dt
        let waitTime = lerp(46, 26, ai / 20.0)
        if mrHugs.framesWaiting >= waitTime && !mrHugs.attacking {
            mrHugs.attacking = true
            mrHugs.direction = Bool.random() ? -1 : 1
            mrHugs.speed = 1.0 / (60.0 * lerp(8, 4, ai / 20.0))
            mrHugs.hp = Int(round(lerp(2, 5, ai / 20.0)))
            mrHugs.attackFrame = lerp(-120, -60, ai / 20.0)
            mrHugs.windowPosition = 0
            mrHugs.angleSpeed = 0
            mrHugs.angle = 0
            mrHugs.yOffset = 0
            mrHugs.ySpeed = 0
            // 2.2.3 oMrHugs_Sprite_Create_0/attack: play approach loop.
            FBAudio.shared.playLoopedSFX("sfxMrHugsApproach")
        }

        guard mrHugs.attacking else { return }

        mrHugs.attackFrame += dt * 60.0
        if mrHugs.attackFrame >= 0 && mrHugs.hp > 0 {
            mrHugs.windowPosition += mrHugs.speed * dt * 60.0
        }
        if mrHugs.windowPosition >= 1 {
            mrHugs.jumped = true
            FBAudio.shared.stopSFX("sfxMrHugsApproach")
            onJumpscare?(Self.mrHugsID)
            return
        }
        if mrHugs.hp <= 0 {
            mrHugs.yOffset += mrHugs.ySpeed * dt * 60.0
            mrHugs.speed *= pow(0.8, dt * 60.0)
            if mrHugs.ySpeed <= 0 {
                mrHugs.ySpeed += 0.4 * dt * 60.0
            } else {
                mrHugs.ySpeed += max(0.25, mrHugs.ySpeed / 3.0) * dt * 60.0
            }
            if mrHugs.yOffset >= 160 {
                mrHugs.attacking = false
                mrHugs.framesWaiting = 0
                mrHugs.windowPosition = 0
            }
        }
    }

    func clickMrHugs(at point: CGPoint, in bounds: CGRect) -> Bool {
        guard mrHugs.attacking && mrHugs.hp > 0 else { return false }
        let rect = mrHugsHitRect(in: bounds)
        guard rect.contains(point) else { return false }

        mrHugs.angleSpeed += (10.0 * (Bool.random() ? 1 : -1)) / Double(max(1, mrHugs.hp))
        mrHugs.hp -= 1
        // 2.2.3 oMrHugs_Sprite_Step_0: hit sound.
        let hit = ["sfxPunch1", "sfxPunch2", "sfxPunch3"]
        FBAudio.shared.playSFX(hit.randomElement() ?? hit[0])
        if mrHugs.hp == 0 {
            mrHugs.angle = 360 * mrHugs.direction
            mrHugs.ySpeed = -7
            // 2.2.3 oMrHugs_Sprite_Step_0: slip + stop approach.
            FBAudio.shared.playSFX("sfxCartoonHitSlip")
            FBAudio.shared.stopSFX("sfxMrHugsApproach")
        }
        return true
    }

    var mrHugsHitRect: CGRect {
        CGRect(x: 280, y: 150, width: 80, height: 80)
    }

    func mrHugsHitRect(in bounds: CGRect) -> CGRect {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        return CGRect(x: center.x - 40, y: center.y - 40, width: 80, height: 80)
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * min(max(t, 0), 1)
    }
}
