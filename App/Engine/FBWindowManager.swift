import Foundation

/// Shared window/doorway slot from SimpleScripts.gml. Only one animatronic may
/// occupy the front window at a time; doorways are tracked per side.
final class FBWindowActor {
    let id: Int
    var mode: String
    var frame: Double = 0
    var timer: Double = 0
    var randomValue: Double
    var spriteFrame: Double = 0
    var leeway: Double = 0
    var tolerance: Double = 1
    var exposure: Double = 0
    var bodyY: Double = 256
    var headY: Double = 256
    var armX: Double = -64
    var armY: Double = 256
    var bodyAngle: Double = 30
    var headAngle: Double = 0
    var waitTime: Double = 99
    var attacking = false
    var needsReset = true
    var side = 0
    var clatterGain: Double = 0
    var doorClosedTime: Double = 0

    init(id: Int, mode: String, randomValue: Double) {
        self.id = id
        self.mode = mode
        self.randomValue = randomValue
    }
}

/// Ports the first window/flashlight wave: oEndoskeleton_Step_0,
/// oWitheredFoxy_Draw_0 and oJackOBonnie_Step_0. Withered Foxy's animation
/// lives in Draw in the original; the state is stepped here every fixed frame.
final class FBWindowManager {

    var onJumpscare: ((Int, Int) -> Void)?

    private let state = FBGameState.shared
    private(set) var actors: [Int: FBWindowActor] = [:]

    private var nightNumber = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private static let order = [5, 13, 47]

    /// Explicit `ai_set` values now live in FBNightSchedule. ID 47 has no
    /// numbered-night entries in the original (`e > Value_46` guard), so it is
    /// excluded from both the specific and the generic ramp.
    // MARK: Lifecycle

    func configure(night: FBNight) {
        switch night {
        case .number(let value):
            nightNumber = max(1, value)
            isCustomNight = false
        case .mode(let m):
            nightNumber = 5
            isCustomNight = (m == "Custom")
        }
        appliedHour = -1
        actors = [:]
        actors[5] = FBWindowActor(id: 5, mode: "Down",
                                  randomValue: Double.random(in: 0.75...1.25))
        actors[13] = FBWindowActor(id: 13, mode: "Reset",
                                   randomValue: Double.random(in: 0.75...1.25))
        actors[47] = FBWindowActor(id: 47, mode: "Wait",
                                   randomValue: Double.random(in: 0.75...1.25))
        state.windowOccupant = -1
        state.doorOccupant = [-1, -1]
    }

    // MARK: Simulation

    func update(hour: Int) {
        applyLevelsIfNeeded(hour: hour)
        if let endo = actors[5] { stepEndoskeleton(endo) }
        if let foxy = actors[13] { stepWitheredFoxy(foxy) }
        if let bonnie = actors[47] { stepJackOBonnie(bonnie) }
    }

    private func level(for id: Int) -> Int {
        guard state.aiLevels.indices.contains(id) else { return 0 }
        return state.aiLevels[id]
    }

    private func stepEndoskeleton(_ actor: FBWindowActor) {
        let ai = level(for: 5)
        if ai == 0 { actor.frame = 0 }

        switch actor.mode {
        case "Down":
            let wait = Double(Int(round((50 - Double(ai) * 2) * actor.randomValue * 60)))
            if actor.frame > wait {
                if windowAvailable() {
                    actor.frame = 0
                    actor.mode = "Readying"
                    // 2.2.3 oEndoskeleton_Step_0: simple_sound(SOUND_Appear=sfxEndoCreak)
                    FBAudio.shared.playSFX("sfxEndoCreak")
                    state.windowOccupant = 5
                } else {
                    actor.frame -= 1
                }
            }
            actor.spriteFrame = 0
        case "Readying":
            if actor.frame > Double(120 - ai * 3) {
                if actor.spriteFrame == 0 {
                    // 2.2.3 oEndoskeleton_Step_0: simple_sound(SOUND_Stare, ...)
                    FBAudio.shared.playSFX("sfxServo")
                }
                actor.spriteFrame = min(actor.spriteFrame + 0.26666666666666666, 3)
            }
            if actor.spriteFrame >= 3 {
                actor.frame = 0
                actor.leeway = 0
                actor.mode = "Active"
            }
        case "Active":
            if actor.frame > Double(120 + ai * 3) {
                actor.frame = 0
                actor.mode = "Returning"
                FBAudio.shared.playSFX("sfxServo")
            }
            if state.flashlight {
                actor.leeway += state.flashlightPower
                let ratio = ai <= 0 ? 0.0 : Double(ai) / 20
                let limit = 30 + (15 - 30) * ratio
                if actor.leeway >= limit {
                    actor.frame = 0
                    actor.mode = "Kill"
                }
            }
        case "Returning":
            if actor.frame > 15 {
                actor.frame = 0
                actor.mode = "Down"
                actor.randomValue = Double.random(in: 0.75...1.25)
                clearWindow(5)
            }
            actor.spriteFrame = max(actor.spriteFrame - 0.26666666666666666, 0)
        case "Kill":
            actor.spriteFrame = 3
            if actor.frame > 30 {
                clearWindow(5)
                FBAudio.shared.playSFX("sfxWindowScare")
                onJumpscare?(5, 0)
            }
        default:
            actor.mode = "Down"
        }
        actor.frame += 1
    }

    private func stepWitheredFoxy(_ actor: FBWindowActor) {
        let ai = level(for: 13)
        if ai == 0 { return }

        let fadeoutTime = 2.5 + (3.5 - 2.5) * (Double(ai) / 20)
        let exposureLimit = 18 + (8 - 18) * (Double(ai) / 20)
        let aimedAtWindow = abs(state.flashlightAimX) < 256
        let flashed = state.flashlight && actor.mode == "Clench"
            && actor.timer < -1 && aimedAtWindow
            && !state.camUp && !state.turnedAround

        if actor.mode == "Reset" {
            actor.timer = Double(Int(round((900 / Double(ai + 10)) * actor.randomValue)))
            actor.mode = "Wait"
            actor.exposure = 0
            actor.tolerance = 1
            actor.bodyY = 256
            actor.headY = 256
            actor.armX = -64
            actor.armY = 256
            actor.bodyAngle = 30
            actor.headAngle = 0
            FBAudio.shared.stopSFX("sfxWindowAmbience")
            FBAudio.shared.stopSFX("sfxFreddleScreech_Foxy")
        }

        if actor.mode == "Wait" && actor.timer <= 0 {
            if windowAvailable() {
                state.windowOccupant = 13
                actor.mode = "Rise"
                actor.tolerance = 1
                // 2.2.3 oWitheredFoxy_Draw_0: SOUND_Creak on appear + screech loop.
                FBAudio.shared.playSFX("sfxEndoCreak")
                FBAudio.shared.playLoopedSFX("sfxFreddleScreech_Foxy")
            } else {
                actor.timer += 1.0 / 60.0
            }
        }

        if actor.mode == "Rise" {
            actor.armX -= actor.armX / 8
            actor.armY -= actor.armY / 8
            if Double(Int(round(actor.armY / 4))) == 0 {
                actor.mode = "Fall"
                // 2.2.3 oWitheredFoxy_Draw_0: SOUND_Slam.
                FBAudio.shared.playSFX("sfxMetalSlam")
            }
        }
        if actor.mode == "Fall" {
            actor.armX -= actor.armX / 8
            actor.armY += actor.armY
            if actor.armY > 90 {
                actor.armY = 0
                actor.mode = "Clench"
            }
        }
        if actor.mode == "Clench" {
            actor.armY += ((-8 - actor.armY) / 4)
        }

        let secondsLeft = actor.tolerance * fadeoutTime
        let willKill = secondsLeft > (exposureLimit - actor.exposure)

        if (actor.tolerance <= 0 || willKill) && actor.mode == "Clench" {
            actor.mode = "Die"
            actor.armY += 50
            actor.timer = 0.25
            FBAudio.shared.stopSFX("sfxWindowAmbience")
            FBAudio.shared.stopSFX("sfxFreddleScreech_Foxy")
            if !willKill {
                // block_tokens() from SimpleScripts.gml.
                state.tokens += 1
                // 2.2.3 oWitheredFoxy_Draw_0: SOUND_Defeated.
                FBAudio.shared.playSFX("sfxShortCircuit")
            }
        }

        if actor.mode != "Die" {
            if actor.timer < -1 {
                if actor.timer >= -1 - 1.0 / 60.0 {
                    // 2.2.3 oWitheredFoxy_Draw_0 Timer == -1: creak + scare + ambience loop.
                    FBAudio.shared.playSFX("sfxEndoCreak")
                    FBAudio.shared.playSFX("sfxWindowScare")
                    FBAudio.shared.playLoopedSFX("sfxWindowAmbience")
                }
                actor.bodyY -= actor.bodyY / 8
                actor.headY -= actor.headY / 10
                actor.bodyAngle -= actor.bodyAngle / 10
                actor.exposure += 1.0 / 60.0
            }
        } else {
            actor.bodyY = min(0.5 + actor.bodyY * 1.5, 256)
            actor.headY = min(0.4 + actor.headY * 1.5, 256)
            if actor.timer > 0 {
                actor.armY -= actor.armY / 4
            } else {
                actor.armY = min(0.25 + actor.armY * 1.5, 256)
            }
            actor.armX += ((-20 - actor.armX) / 8)
            actor.bodyAngle += ((30 - actor.bodyAngle) / 10)
            actor.headAngle += ((30 - actor.bodyAngle) / 5)
            if actor.armY >= 256 {
                actor.mode = "Reset"
                clearWindow(13)
                if willKill {
                    FBAudio.shared.playSFX("sfxWindowScare")
                    onJumpscare?(13, 0)
                }
            }
        }

        if flashed {
            actor.tolerance -= state.flashlightPower / (fadeoutTime * 60)
        }
        actor.timer -= 1.0 / 60.0
    }

    private func stepJackOBonnie(_ actor: FBWindowActor) {
        let ai = level(for: 47)
        if ai == 0 {
            if actor.attacking { FBAudio.shared.stopSFX("sfxJackOBonnieRun") }
            actor.frame = 0
            actor.attacking = false
            actor.needsReset = true
            return
        }

        if actor.needsReset {
            actor.frame = 0
            actor.waitTime = (48 + (23 - 48) * (Double(ai) / 20)) * actor.randomValue
            actor.needsReset = false
            actor.attacking = false
        }

        if !actor.attacking {
            actor.clatterGain = max(actor.clatterGain - 1.0 / 120.0, 0)
            if actor.clatterGain == 0 { actor.armX = 0 }
            let chosen = availableDoorway()
            if actor.frame > actor.waitTime && chosen != 0 {
                actor.doorClosedTime = 0
                actor.frame = 0
                actor.attacking = true
                actor.side = chosen
                occupyDoorway(47, side: chosen)
                actor.clatterGain = 0
                // 2.2.3 oJackOBonnie_Step_0: audio_play_sound_on(SOUND_Approach=sfxJackOBonnieRun)
                FBAudio.shared.playSFX("sfxJackOBonnieRun")
            }
        } else {
            let killTime = 8 + (4.5 - 8) * (Double(ai) / 20)
            actor.clatterGain += 1.5 / (killTime * 60)
            let index = actor.side < 0 ? 0 : 1
            if state.doors[index] {
                actor.doorClosedTime += 1.0 / 60.0
            }
            let aim = state.flashlightAimX
            let aimedAtDoor = abs(aim) > 400 && abs(aim) < 620
                && Self.sign(aim) == actor.side
            let caughtByFlashlight = actor.frame > 1
                && actor.clatterGain > 0.25
                && aimedAtDoor
                && state.flashlight

            if actor.doorClosedTime > 0.5 {
                actor.needsReset = true
                let heat: Double = 5 + (10 - 5) * (Double(ai) / 20)
                state.temperature += heat
                // 2.2.3 oJackOBonnie_Step_0: block + fire impact when door blocks.
                FBAudio.shared.stopSFX("sfxJackOBonnieRun")
                FBAudio.shared.playSFX("sfxBlock")
                FBAudio.shared.playSFX("sfxFireImpact")
                clearDoorway(47, side: actor.side)
            } else if caughtByFlashlight {
                actor.needsReset = true
                state.tokens += 1
                // 2.2.3 oJackOBonnie_Step_0: blocked by flashlight.
                FBAudio.shared.stopSFX("sfxJackOBonnieRun")
                FBAudio.shared.playSFX("sfxFireImpact")
                FBAudio.shared.playSFX("sfxWindowScare")
                clearDoorway(47, side: actor.side)
            }
            if actor.frame > killTime {
                clearDoorway(47, side: actor.side)
                FBAudio.shared.stopSFX("sfxJackOBonnieRun")
                FBAudio.shared.playSFX("sfxWindowScare")
                onJumpscare?(47, actor.side)
            }
        }
        actor.frame += 1.0 / 60.0
    }

    // MARK: Slot helpers (SimpleScripts.gml)

    private func windowAvailable() -> Bool {
        state.windowOccupant == -1
    }

    private func clearWindow(_ id: Int) {
        if state.windowOccupant == id { state.windowOccupant = -1 }
    }

    private func availableDoorway() -> Int {
        var sides: [Int] = []
        if state.doorOccupant[0] == -1 { sides.append(-1) }
        if state.doorOccupant[1] == -1 { sides.append(1) }
        return sides.randomElement() ?? 0
    }

    private func occupyDoorway(_ id: Int, side: Int) {
        let index = side < 0 ? 0 : 1
        if state.doorOccupant.indices.contains(index) {
            state.doorOccupant[index] = id
        }
    }

    private func clearDoorway(_ id: Int, side: Int) {
        let index = side < 0 ? 0 : 1
        if state.doorOccupant.indices.contains(index),
           state.doorOccupant[index] == id {
            state.doorOccupant[index] = -1
        }
    }

    // MARK: AI level ramp

    private func applyLevelsIfNeeded(hour: Int) {
        guard hour != appliedHour else { return }
        appliedHour = hour
        if isCustomNight { return }

        let lvl = 2 + sqrt(Double(nightNumber)) * 4
        let minLvl = max(1, lvl / 2)
        let maxLvl = lvl + 3
        let factor = 1 + (Double(state.difficulty) - 1) * 0.5
        let specificLevels = FBNightSchedule.levels(night: nightNumber,
                                                    throughHour: hour,
                                                    difficulty: state.difficulty)

        var next = [Int: Int]()
        for h in 0...max(0, hour) {
            let base: Double
            switch h {
            case 0, 1: base = minLvl
            case 2, 3: base = lvl
            case 4: base = (maxLvl + lvl) / 2
            default: base = maxLvl
            }
            for id in Self.order {
                // ID 47 is outside the numbered-night guard in the original.
                guard id <= 46 else { continue }
                let generic = Int(round(base * factor))
                let specific = specificLevels[id] ?? 0
                next[id] = max(next[id] ?? 0, generic, specific)
            }
        }

        for id in Self.order where id <= 46 {
            if state.aiLevels.indices.contains(id) {
                state.aiLevels[id] = min(20, next[id] ?? 0)
            }
        }
    }

    private static func sign(_ value: Double) -> Int {
        value < 0 ? -1 : value > 0 ? 1 : 0
    }
}
