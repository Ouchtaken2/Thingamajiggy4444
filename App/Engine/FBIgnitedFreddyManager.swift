import Foundation

/// Ignited Freddy (85) - 2.2.3 GML: oIgnitedFreddy_*.
/// Simplified no-blinds/no-3D adaptation. `flashed` = flashlight aim simplified.
final class FBIgnitedFreddyManager {
    static let id = 85
    var onJumpscare: ((Int) -> Void)?
    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1
    private(set) var active = false
    private(set) var killTimer: Double = 0
    private(set) var totalFlashesNeeded = 0
    private(set) var flashHP: Double = 1
    private(set) var timer: Double = 0
    private(set) var randomizer: Double = Double.random(in: 0.8...1.2)
    private var staticPlaying = false

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let v): nightNumber = max(1, v); isCustomNight = false
        case .mode(let m): nightNumber = 5; isCustomNight = (m == "Custom")
        }
        self.difficulty = max(1, difficulty); appliedHour = -1
        active = false; killTimer = 0; totalFlashesNeeded = 0; flashHP = 1; timer = 0
        randomizer = Double.random(in: 0.8...1.2)
        if staticPlaying { FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static"); staticPlaying = false }
    }
    func update(dt: TimeInterval, hour: Int, flashlight: Bool, windowAvailable: Bool) {
        applySchedule(upToHour: hour); let ai = state.aiLevels[Self.id]; guard ai > 0 else { return }
        let step = dt * 60.0
        let timeToAppear = (70.0 - 34.0 * Double(ai) / 20.0) * randomizer
        let timeToKill = 24.0 - 10.0 * Double(ai) / 20.0
        let timePerFlash = 45.0 - 20.0 * Double(ai) / 20.0
        let flashesNeeded = Int(round(2.0 + 4.0 * Double(ai) / 20.0))
        if timer > timeToAppear && !active && windowAvailable {
            active = true; killTimer = 0; totalFlashesNeeded = flashesNeeded; flashHP = 1
            state.windowOccupant = Self.id
            // 2.2.3 oIgnitedFreddy_Step_0: appear + static loop (gain simplified).
            FBAudio.shared.playSFX("sfxIgnitedFreddy_Laugh")
            FBAudio.shared.playLoopedSFX("sfxIgnitedFreddy_Static")
            staticPlaying = true
        }
        let flashed = active && flashlight // simplified aim
        if active {
            killTimer += step / 60.0
            if killTimer > timeToKill {
                FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static"); staticPlaying = false
                onJumpscare?(Self.id); return
            }
            if flashed && totalFlashesNeeded > 0 {
                flashHP -= dt / max(0.001, timePerFlash)
                if flashHP <= 0 {
                    flashHP = 1; totalFlashesNeeded -= 1
                    // 2.2.3 oIgnitedFreddy_Step_0: hit cue.
                    FBAudio.shared.playSFX("sfxIgnitedFreddy_Hit2")
                    if totalFlashesNeeded <= 0 {
                        active = false; state.windowOccupant = -1
                        // 2.2.3 oIgnitedFreddy_Step_0: leave cue.
                        FBAudio.shared.playSFX("sfxIgnitedFreddy_Hit1")
                        FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static"); staticPlaying = false
                    }
                }
            }
        }
        timer += dt
    }
    var isActive: Bool { state.aiLevels[Self.id] > 0 && active }
    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        if isCustomNight { appliedHour = hour; return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }; appliedHour = hour
    }
}
