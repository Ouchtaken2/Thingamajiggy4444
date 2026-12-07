import Foundation
import CoreGraphics

/// Ports small office/vent special threats from the 2.2.3 export:
/// Lolbit (25, schedule-only/shop inert), Nightmare Mangle (49),
/// Yenndo (54), Bonnet (55).
final class FBSpecialThreatManager {
    static let lolbitID = 25
    static let nightmareMangleID = 49
    static let yenndoID = 54
    static let bonnetID = 55

    var onJumpscare: ((Int) -> Void)?
    var onDisableAudioLure: ((Int, Int) -> Void)? // (seconds, slot)

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    // MARK: Lolbit (25) - shop price modifier; shop not ported, state only.

    struct Lolbit { var active = false }
    private(set) var lolbit = Lolbit()

    // MARK: Nightmare Mangle (49) - oNightmareMangle_*

    struct NightmareMangle {
        var progress: Double = 0
        var offset: Int = 0
    }
    private(set) var nightmareMangle = NightmareMangle()

    // MARK: Yenndo (54) - oYenndo_*

    struct Yenndo {
        var active = false
        var timer: Double = 2
        var recordedDirection = false
        var cameraWasUp = false
        var cooldown: Double = 0
        var scaryMode: Int = 0
    }
    private(set) var yenndo = Yenndo()

    // MARK: Bonnet (55) - oBonnet_*

    struct Bonnet {
        var active = false
        var attackTimer: Double = 0
        var randomizer: Double = Double.random(in: 0.8...1.2)
        var grabbed = false
        var thrown = false
        var x: Double = -999
        var y: Double = -999
        var xSpeed: Double = 0
        var ySpeed: Double = 0
        var jumpOffset: Double = 480
        var jumpSpeed: Double = 0
        var jumpAngle: Double = 0
        var imageAngle: Double = 0
        var angleSpeed: Double = 0
    }
    private(set) var bonnet = Bonnet()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value):
            nightNumber = max(1, value)
            isCustomNight = false
        case .mode(let m):
            nightNumber = 5
            isCustomNight = (m == "Custom")
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        lolbit = Lolbit()
        nightmareMangle = NightmareMangle()
        yenndo = Yenndo()
        bonnet = Bonnet()
        FBAudio.shared.stopSFX("sfxEnnardWarning")
    }

    func level(for id: Int) -> Int { state.aiLevels[id] }

    func update(dt: TimeInterval, hour: Int, camUp: Bool, turnedAround: Bool) {
        applySchedule(upToHour: hour)
        updateLolbit()
        updateNightmareMangle(dt: dt)
        updateYenndo(dt: dt, camUp: camUp, turnedAround: turnedAround)
        updateBonnet(dt: dt)
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        if isCustomNight {
            appliedHour = hour
            return
        }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels {
            state.aiLevels[id] = max(state.aiLevels[id], value)
        }
        appliedHour = hour
    }

    // MARK: Lolbit

    private func updateLolbit() {
        lolbit.active = state.aiLevels[Self.lolbitID] > 0
    }

    // MARK: Nightmare Mangle

    private func updateNightmareMangle(dt: TimeInterval) {
        let ai = state.aiLevels[Self.nightmareMangleID]
        guard ai > 0 else {
            FBAudio.shared.stopSFX("sfxEnnardWarning")
            return
        }
        // 2.2.3 oNightmareMangle_Create_0/Step_0: ambience loop (gain simplified).
        FBAudio.shared.playLoopedSFX("sfxEnnardWarning")
        let stepScale = dt * 60.0
        let leftLure = state.audioLure.x == 87 && state.audioLure.y == 87
        let rightLure = state.audioLureAlt.x == 87 && state.audioLureAlt.y == 87
        nightmareMangle.offset = Int(floor((nightmareMangle.progress * 208.0) / 16.0)) * 16
        if nightmareMangle.offset < 48 { nightmareMangle.offset = 0 }

        if leftLure || rightLure {
            nightmareMangle.progress -= 0.0033333333333333335 * stepScale
            let off = Int(floor((nightmareMangle.progress * 208.0) / 16.0)) * 16
            if off <= 0 {
                nightmareMangle.progress = 0
                let seconds = Int(round(15.0 + 15.0 * (Double(ai) / 20.0)))
                if leftLure { onDisableAudioLure?(seconds, 0) }
                if rightLure { onDisableAudioLure?(seconds, 1) }
                // 2.2.3 oNightmareMangle_Step_0: bite when lure catches.
                FBAudio.shared.playSFX("sfxBiteOf87")
            }
        } else {
            nightmareMangle.progress += (1.0 / (60.0 * (120.0 - 70.0 * (Double(ai) / 20.0)))) * stepScale
            if nightmareMangle.progress >= 1 {
                nightmareMangle.progress = 1
                FBAudio.shared.stopSFX("sfxEnnardWarning")
                onJumpscare?(Self.nightmareMangleID)
            }
        }
    }

    /// Special vent-map lure position used by Nightmare Mangle.
    func clickNightmareMangleLure(slot: Int) {
        let ai = state.aiLevels[Self.nightmareMangleID]
        guard ai > 0 else { return }
        if slot == 1 {
            state.audioLureAlt = (87, 87)
        } else {
            state.audioLure = (87, 87)
        }
        // 2.2.3 oNightmareMangle_Step_0: lure place cue.
        FBAudio.shared.playSFX("sfxCamSwitch")
    }

    var nightmareMangleActive: Bool { state.aiLevels[Self.nightmareMangleID] > 0 }
    var nightmareMangleProgress: Double { nightmareMangle.progress }

    // MARK: Yenndo

    private func updateYenndo(dt: TimeInterval, camUp: Bool, turnedAround: Bool) {
        let ai = state.aiLevels[Self.yenndoID]
        let cameraFacing = turnedAround
        if camUp { yenndo.cameraWasUp = true }
        let step = dt

        if !yenndo.active && (yenndo.recordedDirection != cameraFacing || (yenndo.cameraWasUp && !camUp)) {
            var likelihood = 1.0
            let canEnter = true
            yenndo.recordedDirection = cameraFacing
            if yenndo.cameraWasUp {
                yenndo.cameraWasUp = false
                likelihood = 1.0
            } else if cameraFacing {
                likelihood = 1.0
            } else {
                likelihood = 0.8
            }
            if canEnter && Double.random(in: 0...1) <= (likelihood * (0.5 + 0.5 * (Double(ai) / 20.0))) && yenndo.cooldown <= 0 && ai > 0 {
                yenndo.active = true
                yenndo.timer = 2.0 - 0.5 * (Double(ai) / 20.0)
                yenndo.scaryMode = Int.random(in: 0...50) == 0 ? 1 : 0
                if Int.random(in: 0...100) == 77 { yenndo.scaryMode = 2 }
                if Int.random(in: 0...1000) == 77 { yenndo.scaryMode = 3 }
            }
        } else if yenndo.active {
            if yenndo.timer <= 0 {
                yenndo.active = false
                onJumpscare?(Self.yenndoID)
                return
            }
            if state.maskDown {
                yenndo.active = false
                yenndo.cooldown = 15.0 - 10.0 * (Double(ai) / 20.0)
                return
            }
            if yenndo.recordedDirection != cameraFacing {
                yenndo.active = false
                yenndo.cooldown = 15.0 - 10.0 * (Double(ai) / 20.0)
            }
            yenndo.timer -= step
        }

        if yenndo.cooldown > 0 { yenndo.cooldown -= step }
    }

    var yenndoVisible: Bool { yenndo.active && state.aiLevels[Self.yenndoID] > 0 }
    var yenndoImageIndex: Int {
        if yenndo.scaryMode == 1 { return 1 + (Int(floor(yenndo.timer * 30)) % 2) }
        if yenndo.scaryMode == 3 { return 0 }
        return yenndo.scaryMode == 2 ? 3 : 0
    }

    // MARK: Bonnet

    private func updateBonnet(dt: TimeInterval) {
        let ai = state.aiLevels[Self.bonnetID]
        guard ai > 0 else { return }
        let step = dt
        if !bonnet.active {
            let timeToAttack = 25.0 - 14.0 * (Double(ai) / 20.0)
            if bonnet.attackTimer > (timeToAttack * bonnet.randomizer) {
                bonnet.active = true
                bonnet.grabbed = false
                bonnet.thrown = false
                bonnet.xSpeed = 0
                bonnet.ySpeed = 0
                bonnet.jumpOffset = 480
                bonnet.jumpSpeed = 0
                bonnet.jumpAngle = Double.random(in: -30...30)
                bonnet.imageAngle = bonnet.jumpAngle
                bonnet.angleSpeed = 0
                bonnet.x = -999
                bonnet.y = -999
                // 2.2.3 oBonnet_Step_0: appear cues (voice lines omitted - dynamic).
                FBAudio.shared.playSFX("sfxSalvage_WireDrop")
                FBAudio.shared.playSFX("sfxCartoonPop")
            }
        } else if !bonnet.grabbed && !bonnet.thrown {
            bonnet.x = 320 + cos((bonnet.jumpAngle - 90) * .pi / 180) * (bonnet.jumpOffset + 128)
            bonnet.y = 180 + sin((bonnet.jumpAngle - 90) * .pi / 180) * bonnet.jumpOffset - 160
            bonnet.jumpOffset += bonnet.jumpSpeed
            bonnet.jumpSpeed += ((128 - bonnet.jumpOffset) / 4 - bonnet.jumpSpeed) * 0.25
            bonnet.imageAngle = bonnet.jumpAngle + sin(bonnet.attackTimer * 10 * 60 * .pi / 180) * 10
        } else if bonnet.thrown {
            bonnet.x += bonnet.xSpeed
            bonnet.y += bonnet.ySpeed
            bonnet.imageAngle = atan2(bonnet.ySpeed, bonnet.xSpeed) * 180 / .pi - 90
            bonnet.ySpeed += 0.5
            if abs(bonnet.x - 320) > 640 || abs(bonnet.y - 180) > 480 {
                bonnet.active = false
                bonnet.attackTimer = 0
                bonnet.randomizer = Double.random(in: 0.8...1.2)
                // 2.2.3 oBonnet_Step_0: crash on throw-offscreen.
                FBAudio.shared.playSFX("sfxWoodBreak")
            }
        }
        bonnet.attackTimer += step
    }

    /// Pointer interaction for Bonnet: grab on press, throw on release.
    func bonnetPointerDown(at point: CGPoint) -> Bool {
        guard bonnet.active, !bonnet.thrown else { return false }
        let rect = CGRect(x: bonnet.x - 40, y: bonnet.y - 40, width: 80, height: 80)
        if rect.contains(point) {
            bonnet.grabbed = true
            // 2.2.3 oBonnet_Step_1: grab/pluck.
            FBAudio.shared.playSFX("sfxPluck")
            return true
        }
        return false
    }

    func bonnetPointerDrag(to point: CGPoint) {
        guard bonnet.active, bonnet.grabbed, !bonnet.thrown else { return }
        let dx = (point.x - CGFloat(bonnet.x)) / 2
        let dy = (point.y - CGFloat(bonnet.y)) / 2
        bonnet.x += Double(dx)
        bonnet.y += Double(dy)
    }

    func bonnetPointerUp(from point: CGPoint, previous: CGPoint) {
        guard bonnet.active, bonnet.grabbed, !bonnet.thrown else { return }
        let vx = (Double(point.x - previous.x)) / 3.0
        let vy = (Double(point.y - previous.y)) / 3.0
        if hypot(vx, vy) >= 8 {
            bonnet.grabbed = false
            bonnet.thrown = true
            bonnet.xSpeed = vx
            bonnet.ySpeed = vy
            // 2.2.3 oBonnet_Step_0: throw (yell voice omitted - dynamic).
            FBAudio.shared.playSFX("sfxSalvage_WireShoot")
        } else {
            bonnet.grabbed = false
        }
    }

    var bonnetVisible: Bool { bonnet.active && state.aiLevels[Self.bonnetID] > 0 }
    var bonnetRect: CGRect { CGRect(x: bonnet.x - 40, y: bonnet.y - 40, width: 80, height: 80) }
}
