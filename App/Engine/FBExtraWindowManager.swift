import Foundation

/// Ports simple window-occupant threats from 2.2.3 export:
/// Roxy (67, oRoxy_*) and Monty (68, oMonty_*).
final class FBExtraWindowManager {
    static let roxyID = 67
    static let montyID = 68

    var onJumpscare: ((Int) -> Void)?
    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Roxy {
        var active = false
        var frame: Double = 0
        var waitTime: Double = 3
        var angleOffset: Double = 45
        var yOffset: Double = 100
        var yOffsetSpeed: Double = 0
        var angleShift: Double = 0
        var satisfied = false
        var satisfaction: Double = 0
        var rage: Double = 0
        var angleSpeed: Double = 0
    }
    private(set) var roxy = Roxy()

    struct Monty {
        var active = false
        var waitTime: Double = 30
        var pose: Int = 0
        var yOffset: Double = 180
        var yOffsetSpeed: Double = 0
        var offsetTarget: Double = 180
        var poseTimer: Double = 0
        var changePose = false
        var flashed = false
        var flashFrames: Double = 0
        var posesUntilVulnerable: Int = 3
        var vulnerablePosesMissed: Double = 0
    }
    private(set) var monty = Monty()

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
        roxy = Roxy()
        monty = Monty()
        roxy.waitTime = roxyResetWait(ai: 0)
        monty.waitTime = montyResetWait(ai: 0)
        FBAudio.shared.stopSFX("sfxRoxyAmbience")
        FBAudio.shared.stopSFX("sfxRoxyCharge")
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        updateRoxy(dt: dt)
        updateMonty(dt: dt)
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        if isCustomNight {
            appliedHour = hour
            return
        }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }

    private func windowAvailable(for id: Int) -> Bool {
        state.windowOccupant < 0 || state.windowOccupant == id
    }

    // MARK: Roxy (67)

    private func roxyResetWait(ai: Int) -> Double { Double.random(in: 0.8...1.2) * (52.0 - 24.0 * Double(ai) / 20.0) }

    private func updateRoxy(dt: TimeInterval) {
        let ai = state.aiLevels[Self.roxyID]
        let step = dt * 60.0
        let lookFrame: Double = 60
        let lookedAt = abs(state.flashlightAimX) < 128 && !state.camUp && !state.turnedAround

        if roxy.active {
            let speedup = 1.0 + (roxy.rage / max(0.01, 7.5 - 5.0 * Double(ai) / 20.0))
            if roxy.satisfied {
                roxy.yOffset += roxy.yOffsetSpeed * step
                let target: Double = roxy.frame < 90 ? 0 : 160
                roxy.yOffsetSpeed = lerp(roxy.yOffsetSpeed, (target - roxy.yOffset) * 0.2, 0.25)
                if roxy.frame >= 120 {
                    FBAudio.shared.stopSFX("sfxRoxyAmbience")
                    FBAudio.shared.stopSFX("sfxRoxyCharge")
                    roxy.active = false
                    roxy.waitTime = roxyResetWait(ai: ai)
                    if state.windowOccupant == Self.roxyID { state.windowOccupant = -1 }
                    roxy = Roxy(); roxy.waitTime = roxyResetWait(ai: ai)
                }
            } else {
                if roxy.frame < 45 {
                    roxy.angleOffset *= pow(0.92, step)
                    roxy.yOffset *= pow(0.92, step)
                } else if roxy.frame < lookFrame {
                    roxy.angleOffset += ((20 - roxy.angleOffset) / 5.0) * step
                } else if Int(roxy.frame) == Int(lookFrame) {
                    roxy.angleSpeed = -8
                    // 2.2.3 oRoxy_Step_0: look/whip cue.
                    FBAudio.shared.playSFX("sfxWhipCrack")
                } else {
                    roxy.angleOffset += roxy.angleSpeed * step
                    roxy.angleSpeed = lerp(roxy.angleSpeed, (0 - roxy.angleOffset) * 0.3, 0.2)
                    roxy.angleShift += ((1 - roxy.angleShift) / 15.0) * step
                    let maxRage = 7.5 - 5.0 * Double(ai) / 20.0
                    let quota = 2.0 + 3.0 * Double(ai) / 20.0
                    if lookedAt {
                        roxy.satisfaction += dt
                        roxy.rage = max(0, roxy.rage - dt / 5.0)
                    } else {
                        roxy.satisfaction = max(0, roxy.satisfaction - dt / 2.0)
                        roxy.rage += dt * (state.camUp ? 0.5 : 1.0)
                    }
                    if roxy.rage >= maxRage {
                        FBAudio.shared.stopSFX("sfxRoxyAmbience")
                        FBAudio.shared.stopSFX("sfxRoxyCharge")
                        onJumpscare?(Self.roxyID); roxy.active = false; if state.windowOccupant == Self.roxyID { state.windowOccupant = -1 }; return
                    }
                    if roxy.satisfaction >= 5.0 {
                        roxy.satisfied = true
                        roxy.angleSpeed = 2
                        roxy.yOffsetSpeed = 10
                        roxy.frame = 0
                        // 2.2.3 oRoxy_Step_0: complete cue (voicelines omitted).
                        FBAudio.shared.playSFX("sfxRoxyComplete")
                        FBAudio.shared.stopSFX("sfxRoxyAmbience")
                        FBAudio.shared.stopSFX("sfxRoxyCharge")
                    }
                }
            }
            roxy.frame += step
        } else if ai > 0 {
            roxy.waitTime -= dt
            if roxy.waitTime <= 0 && windowAvailable(for: Self.roxyID) {
                roxy.active = true
                roxy.frame = 0
                roxy.angleSpeed = 0
                roxy.angleOffset = 45
                roxy.yOffset = 100
                roxy.yOffsetSpeed = 0
                roxy.angleShift = 0
                roxy.satisfied = false
                roxy.satisfaction = 0
                roxy.rage = 0
                state.windowOccupant = Self.roxyID
                // 2.2.3 oRoxy_Step_0: creak/ambience/charge on appear (simplified, no voicelines/gain).
                FBAudio.shared.playSFX("sfxEndoCreak")
                FBAudio.shared.playLoopedSFX("sfxRoxyAmbience")
                FBAudio.shared.playLoopedSFX("sfxRoxyCharge")
            }
        }
    }

    // MARK: Monty (68)

    private func montyResetWait(ai: Int) -> Double { Double.random(in: 0.9...1.1) * (46.0 - 25.0 * Double(ai) / 20.0) }
    private func setMontyVulnerable(ai: Int) { monty.posesUntilVulnerable = Int(round(Double.random(in: 2...4) + (Double.random(in: 3...3) * Double(ai) / 20.0))) }

    private func updateMonty(dt: TimeInterval) {
        let ai = state.aiLevels[Self.montyID]
        let step = dt * 60.0
        if monty.active {
            if !monty.flashed {
                if monty.poseTimer >= 60 {
                    monty.yOffsetSpeed = 0
                    monty.changePose = true
                    monty.poseTimer = 0
                    monty.offsetTarget = 16
                    monty.yOffsetSpeed = 2
                    if monty.vulnerablePosesMissed <= 0 { monty.offsetTarget = 180 }
                }
                if monty.changePose && monty.yOffsetSpeed < 0 {
                    if monty.vulnerablePosesMissed <= 0 {
                        onJumpscare?(Self.montyID)
                        monty.active = false
                        if state.windowOccupant == Self.montyID { state.windowOccupant = -1 }
                        monty.waitTime = montyResetWait(ai: ai)
                        return
                    }
                    monty.changePose = false
                    monty.offsetTarget = 0
                    monty.yOffsetSpeed = -4
                    // 2.2.3 oMonty_Step_0: pose change cue (voicelines omitted).
                    FBAudio.shared.playSFX("sfxWhipCrack")
                    if monty.posesUntilVulnerable == 0 {
                        setMontyVulnerable(ai: ai)
                        monty.vulnerablePosesMissed -= 1
                    } else if !state.flashlight {
                        monty.posesUntilVulnerable -= 1
                    }
                    monty.pose = (monty.pose + 1) % 4
                    monty.vulnerablePosesMissed -= 0.2
                }
                if state.flashlight && monty.posesUntilVulnerable > 0 { monty.posesUntilVulnerable = max(monty.posesUntilVulnerable, 3) }
                monty.poseTimer += 1.0 + Double(ai) / 20.0
            } else {
                if monty.flashFrames >= 60 {
                    monty.offsetTarget = 180
                    if monty.yOffset >= monty.offsetTarget {
                        monty.active = false
                        monty.flashed = false
                        monty.vulnerablePosesMissed = 0
                        monty.posesUntilVulnerable = 1
                        if state.windowOccupant == Self.montyID { state.windowOccupant = -1 }
                        monty.waitTime = montyResetWait(ai: ai)
                    }
                }
                monty.flashFrames += step
            }
            if state.flashlight && !state.camUp && !state.turnedAround && !monty.flashed && monty.posesUntilVulnerable == 0 {
                monty.flashed = true
                monty.yOffsetSpeed = -16
                monty.offsetTarget = 0
                monty.flashFrames = 0
                if state.windowOccupant == Self.montyID { state.windowOccupant = -1 }
                // 2.2.3 oMonty_Step_0: stunned cue (voicelines omitted).
                FBAudio.shared.playSFX("sfxMontyStun")
            }
            monty.yOffset += monty.yOffsetSpeed * step
            if monty.flashFrames >= 60 {
                monty.yOffsetSpeed = lerp(monty.yOffsetSpeed, (monty.offsetTarget - monty.yOffset) * 0.4, 0.05)
            } else {
                monty.yOffsetSpeed = lerp(monty.yOffsetSpeed, (monty.offsetTarget - monty.yOffset) * 0.5, 0.4)
            }
        } else if ai > 0 {
            monty.waitTime -= dt
            if monty.waitTime <= 0 && windowAvailable(for: Self.montyID) {
                monty.active = true
                monty.pose = 0
                monty.yOffset = 180
                monty.yOffsetSpeed = -2
                monty.offsetTarget = 0
                monty.poseTimer = 0
                monty.changePose = false
                monty.flashed = false
                monty.flashFrames = 0
                setMontyVulnerable(ai: ai)
                monty.vulnerablePosesMissed = Double(Int(round(6.0 - 2.0 * Double(ai) / 20.0)))
                state.windowOccupant = Self.montyID
                // 2.2.3 oMonty_Step_0: appear whoosh/whistle (voicelines omitted).
                FBAudio.shared.playSFX("sfxMontyWoosh")
                FBAudio.shared.playSFX("sfxMontyWhistle")
            }
        }
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    var roxyActive: Bool { roxy.active && state.aiLevels[Self.roxyID] > 0 }
    var montyActive: Bool { monty.active && state.aiLevels[Self.montyID] > 0 }
}
