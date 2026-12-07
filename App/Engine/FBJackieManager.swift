import Foundation

/// Jackie (74) - 2.2.3 GML: oJackie_*.
/// Office crank threat. When active, kill timer runs; cranking slows it. Wind
/// crank in clockwise direction to lower Jackie; enough progress defeats her.
/// Native simplified: no 3D sprites, no audio, no circular mouse drag/window
/// reset; tap CRANK repeatedly.
final class FBJackieManager {
    static let id = 74

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private(set) var active = false
    private(set) var defeated = false
    private(set) var cranking = false
    private(set) var killTimer: Double = 999
    private(set) var headTargetY: Double = 160
    private(set) var permanentProgressGain: Double = 0
    private(set) var crankAngle: Double = 0
    private(set) var frame: Double = 0
    private(set) var randomizer: Double = Double.random(in: 0.8...1.2)
    private var crankSoundCooldown: Double = 0

    let defaultHeadTarget: Double = 160
    let defeatPosition: Double = -144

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
        initialize()
        active = false
    }

    func update(dt: TimeInterval, hour: Int, camUp: Bool, turnedAround: Bool) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]

        if !active {
            guard ai > 0 else { return }
            frame += dt
            let timeToAppear = (62.0 - 31.0 * Double(ai) / 20.0) * randomizer
            if frame >= timeToAppear {
                initialize()
                killTimer = 12.0 - 6.0 * Double(ai) / 20.0
                active = true
                frame = 0.25
                // 2.2.3 oJackie_Step_0: drop/slam/popup on appear (voiceline omitted).
                FBAudio.shared.playSFX("sfxSalvage_WireDrop")
                FBAudio.shared.playSFX("sfxMetalSlam")
                FBAudio.shared.playSFX("sfxJackie_Popup")
            }
            return
        }

        // Simplified crank control; native tap button drives `cranking` pulses.
        if frame > 1.0 {
            if cranking {
                killTimer -= dt * 0.25 // GML 0.0041667/frame at 60fps
            } else {
                killTimer -= dt
                if killTimer <= 0 { onJumpscare?(Self.id); return }
            }
        }
        frame += dt

        if !cranking && !defeated {
            headTargetY = defaultHeadTarget - permanentProgressGain
        }
        if headTargetY <= defeatPosition && !defeated {
            defeated = true
            cranking = false
            // 2.2.3 oJackie_Step_0: impact/release cues (simplified).
            FBAudio.shared.stopSFX("sfxJackie_Pull")
            FBAudio.shared.playSFX("sfxMetalImpact")
            FBAudio.shared.playSFX("sfxJackie_Released")
        }
        if defeated && frame > 1 {
            // simplified retract + clear
            frame += dt
            if frame > 3 {
                active = false
                defeated = false
                frame = 0
                FBAudio.shared.stopSFX("sfxJackie_Pull")
            }
        }
    }

    func setCranking(_ value: Bool) {
        cranking = value && active && !defeated
    }

    /// Simplified clockwise crank tap. `amount` positive = clockwise progress.
    func applyCrank(_ amount: Double) {
        guard active, !defeated else { return }
        let ai = state.aiLevels[Self.id]
        let crankitude = amount * (1.25 - 0.65 * Double(ai) / 20.0) // GML AngDiff/-10 simplified to +progress
        if headTargetY <= defaultHeadTarget || crankitude >= 0 {
            crankAngle += amount
            headTargetY -= crankitude
            permanentProgressGain += crankitude / (2.0 + 3.0 * Double(ai) / 20.0)
        }
        cranking = true
        FBAudio.shared.playLoopedSFX("sfxJackie_Pull") // 2.2.3 oJackie_Draw_77: pull loop while cranking.
        crankSoundCooldown -= 1
        if crankSoundCooldown <= 0 {
            FBAudio.shared.playSFX("sfxJackie_Crank")
            crankSoundCooldown = 3
        }
    }

    func releaseCrank() { cranking = false; FBAudio.shared.stopSFX("sfxJackie_Pull") }

    var isActive: Bool { state.aiLevels[Self.id] > 0 && active }

    private func initialize() {
        frame = 0
        killTimer = 999
        defeated = false
        cranking = false
        crankAngle = 0
        headTargetY = defaultHeadTarget
        permanentProgressGain = 0
        randomizer = Double.random(in: 0.8...1.2)
        FBAudio.shared.stopSFX("sfxJackie_Pull")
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
}
