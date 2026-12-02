import Foundation

/// Bon (82) - 2.2.3 GML: oBon_*, oBonZapper_*.
/// Stands in the left office corner; aggro rises over time. Turn around and use
/// the back-office shock button to reset before full activation. Once fully
/// activated, shock only delays the jumpscare; limited zap lives.
final class FBBonManager {
    static let id = 82

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    private(set) var aggro: Double = 0
    private(set) var aggroGainTimer: Double = 1
    private(set) var randomizer: Double = Double.random(in: 0.8...1.2)
    private(set) var shockTimer: Double = 0
    private(set) var lives: Int = 9
    private(set) var activated: Bool = false

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        aggro = 0
        aggroGainTimer = 1
        randomizer = Double.random(in: 0.8...1.2)
        shockTimer = 0
        let ns = max(1.0, state.nightSpeedup)
        lives = max(1, Int((9.0 / ns).rounded()))
        activated = false
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }

        if shockTimer > 0 {
            shockTimer = max(0, shockTimer - dt)
        }

        let secondsToActivation = 80.0 - 40.0 * Double(ai) / 20.0
        let boostInterval = 1.0
        if aggroGainTimer <= 0 {
            if aggro >= 1 {
                aggro = 0
                activated = false
                onJumpscare?(Self.id)
                return
            }
            aggro += (randomizer * boostInterval) / max(1.0, secondsToActivation)
            aggroGainTimer = boostInterval * Double.random(in: 0.8...1.2)
            if aggro >= 1 {
                activated = true
                aggroGainTimer = (Double.random(in: 0.75...1.25) * secondsToActivation) / 5.0
            }
        } else {
            aggroGainTimer -= dt
        }
    }

    /// Back-office shock button. Mirrors oBonZapper_Other_10 + oBon.when_zapped().
    @discardableResult
    func handleShock(turnaroundAccessible: Bool) -> Bool {
        let ai = state.aiLevels[Self.id]
        guard ai > 0, turnaroundAccessible else { return false }
        if shockTimer > 0 || lives <= 0 { return false }

        lives -= 1
        if aggro < 1 {
            randomizer = (2.0 - randomizer) * Double.random(in: 0.8...1.2)
            aggro = -0.1
            activated = false
        } else {
            aggroGainTimer += 1.0
        }
        shockTimer = 3.5
        let drain = Int(round(max(1.0, state.nightSpeedup)))
        state.power = max(-999, state.power - Double(drain))
        return true
    }

    var isVisible: Bool { state.aiLevels[Self.id] > 0 }
    var zapAvailable: Bool { lives > 0 && shockTimer <= 0 }
    var aggroDisplay: Double { min(1.0, max(0.0, aggro)) }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }
}
