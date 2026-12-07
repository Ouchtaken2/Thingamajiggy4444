import Foundation

/// Combined batch of 5 simplified animatronic threats (2.2.3 GML):
/// Sun & Moon 70, Very Informative Pig 72, The Mimic 73, Sleepy Moon 78, Vlad & Clara 83.
/// Native simplifications documented per ID; schedule via FBNightSchedule.
final class FBFiveGroupManager {
    static let sunMoonID = 70
    static let vipID = 72
    static let mimicID = 73
    static let sleepyMoonID = 78
    static let vladClaraID = 83

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1
    private var lastVIPHour = -1
    private var mimicTimer: Double = 0
    private var mimicMovementTimer: Double = 30
    private var mimicKillTimer: Double = 120

    // VIP72
    private(set) var realQuota = 0
    private(set) var visualTokenQuota: Double = 0
    private(set) var vipFrame: Double = 999
    // SleepyMoon78
    private(set) var moonMeter: [Double] = Array(repeating: 0, count: 20)
    private(set) var disabledMinigames: [Bool] = Array(repeating: false, count: 20)
    // Mimic73
    private(set) var mimicSuits: [Int] = []
    private(set) var possessedSuit = 0
    private(set) var mimicCurrentPosition = 0
    private var mimicStaticPlaying = false
    private(set) var mimicLives = 1
    // Sun&Moon70 simplified no-blinds
    private(set) var sunOrMoon = false
    // Vlad&Clara83 simplified no-TV
    private(set) var vladClaraActive = false
    private var vladClaraSounded = false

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
        mimicLives = max(1, Int(round(3.0 / max(1.0, state.nightSpeedup))))
        mimicStaticPlaying = false
        vladClaraSounded = false
        vladClaraActive = false
        FBAudio.shared.stopSFX("sfxMimicGarble")
        FBAudio.shared.stopSFX("sfxTV_Static")
    }

    func update(dt: TimeInterval, hour: Int, timer: Double) {
        applySchedule(upToHour: hour)
        updateVIP(dt: dt, timer: timer)
        updateMimic(dt: dt, timer: timer)
        updateSunMoon(dt: dt, hour: hour)
        updateVladClara(dt: dt)
    }

    // MARK: VIP72
    private func updateVIP(dt: TimeInterval, timer: Double) {
        let ai = state.aiLevels[Self.vipID]
        guard ai > 0 else { return }
        let interval = 60.0
        let ns = max(1.0, state.nightSpeedup)
        let nightTimer = timer - ((1.0 - (1.0 / ns)) * 360.0)
        let nightScaler = (ns + 1.0) / 4.0 // lerp(nightSpeedup,1,0.5)/2
        let tokensPer = Double(Int(floor((5.0 + 5.0 * Double(ai) / 20.0) * nightScaler)))
        realQuota = Int(floor((floor(max(nightTimer - 1, 0) / interval) + 1) * Double(tokensPer)))
        if nightTimer > 0 && fmod(timer, interval) >= interval - 1.5 && lastVIPHour != Int(timer) {
            vipFrame = 0
            lastVIPHour = Int(timer)
        }
        vipFrame += dt * 60
        if vipFrame == 90 {
            if state.tokens < realQuota { onJumpscare?(Self.vipID) }
        }
        if visualTokenQuota < Double(realQuota) && vipFrame >= 150 { visualTokenQuota += dt * 15.0 }
    }

    func jumpscareAt6AM() -> Bool {
        var fired = false
        if state.aiLevels[Self.vipID] > 0 && state.tokens < realQuota { onJumpscare?(Self.vipID); fired = true }
        if state.aiLevels[Self.mimicID] > 0 && mimicLives > 0 { onJumpscare?(Self.mimicID); fired = true }
        return fired
    }

    // MARK: Mimic73 simplified suits
    private func updateMimic(dt: TimeInterval, timer: Double) {
        let ai = state.aiLevels[Self.mimicID]
        guard ai > 0 else { return }
        if mimicSuits.isEmpty {
            let total = max(4, Int(round(4.0 + 4.0 * Double(ai) / 20.0)))
            mimicSuits = Array(0..<total).map { $0 }.shuffled()
            possessedSuit = Int.random(in: 0..<max(1, mimicSuits.count))
            mimicKillTimer = min(120, 360 - timer)
            moveMimicSuits()
        }
        // 2.2.3 oMimic_Step_0: static loop while active.
        if !mimicStaticPlaying {
            FBAudio.shared.playLoopedSFX("sfxMimicGarble")
            mimicStaticPlaying = true
        }
        mimicMovementTimer -= dt
        if mimicMovementTimer <= 0 { mimicMovementTimer = 30; moveMimicSuits() }
        mimicKillTimer -= dt
        if mimicKillTimer <= 0 {
            FBAudio.shared.stopSFX("sfxMimicGarble"); mimicStaticPlaying = false
            onJumpscare?(Self.mimicID); mimicKillTimer = 120
        }
    }

    func moveMimicSuits() {
        guard !mimicSuits.isEmpty else { return }
        mimicSuits.shuffle()
        mimicCurrentPosition = (mimicCurrentPosition + 1) % 4
        // 2.2.3 oMimic_Step_0: move cue on suit shuffle.
        FBAudio.shared.playSFX("sfxMimicMove")
    }

    func markMimicWrong() { mimicLives = max(0, mimicLives - 1) }
    func clearMimic() { mimicLives = max(1, mimicLives); mimicSuits = [] }

    // MARK: SleepyMoon78 simplified no-minigame-integration
    func moonGain(minigame: Int, amount: Double, death: Bool = false) {
        let ai = state.aiLevels[Self.sleepyMoonID]
        guard ai > 0, minigame >= 0, minigame < moonMeter.count else { return }
        let aiScaler = 0.25 + 1.0 * Double(ai) / 20.0 // lerp(.25,1.25,ai/20)
        let ns = max(1.0, state.nightSpeedup)
        let nightScaler = ns + (1.0 - ns) * 0.75 // lerp(nightSpeedup,1,.75)
        moonMeter[minigame] = min(100, moonMeter[minigame] + amount * (1.0/36.0) * (death ? 60.0 * (60.0 / (8.0 - 3.0*Double(ai)/20.0)) : 1.0) * nightScaler * aiScaler)
        if moonMeter[minigame] >= 100 && !disabledMinigames[minigame] {
            disabledMinigames[minigame] = true
            // 2.2.3 oSleepyMoon_Draw_0: fail/glitch then laugh on disable (simplified timing).
            FBAudio.shared.playSFX("sfxBitExplosionAlt")
            FBAudio.shared.playSFX("sfxMinigameStartup")
            FBAudio.shared.playSFX("sfxMoonLaugh")
        }
    }

    // MARK: Sun&Moon70 simplified no-blinds
    private func updateSunMoon(dt: TimeInterval, hour: Int) {
        let ai = state.aiLevels[Self.sunMoonID]
        guard ai > 0 else { return }
        // Simplified: alternate sun/moon; no native blinds system.
        sunOrMoon = (hour % 2 == 0)
    }

    // MARK: Vlad&Clara83 simplified no-TV
    private func updateVladClara(dt: TimeInterval) {
        let ai = state.aiLevels[Self.vladClaraID]
        guard ai > 0 else { return }
        if !vladClaraActive {
            // 2.2.3 oVladClara_Step_0: TV switch/static on activation (simplified; voicelines omitted).
            FBAudio.shared.playSFX("sfxTV_SwitchOn")
            FBAudio.shared.playLoopedSFX("sfxTV_Static")
            vladClaraSounded = true
        }
        vladClaraActive = true // simplified visual; no native TV interruption
    }

    func isActive(_ id: Int) -> Bool { state.aiLevels[id] > 0 }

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
