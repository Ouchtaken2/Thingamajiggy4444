import Foundation

/// Chica's Magic Rainbow (52) - 2.2.3 GML: oChicasMagicRainbow_*.
/// Spawns simplified shooters; magic bullets drain power. No 3D rendering/audio.
final class FBChicasMagicRainbowManager {
    static let id = 52

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Shooter { var patternType: Int; var ai: Int; var x: Double; var y: Double }
    private(set) var shooters: [Shooter] = []
    private(set) var waitTime: Double = 0
    private(set) var powerDrain: Double = 1
    private(set) var timesHit = 0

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
        let ai = state.aiLevels[Self.id]
        waitTime = Double(Int((20.0 - 10.0 * Double(ai) / 20.0) * Double.random(in: 0.9...1.1)))
        powerDrain = 1
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0, ai < 21 else { return }
        if waitTime > 0 {
            waitTime -= dt
            if waitTime <= 0 {
                spawnShooter(patternType: 0, ai: ai,
                             x: Double.random(in: 96...544), y: Double.random(in: 96...264))
                waitTime = Double(Int((20.0 - 10.0 * Double(ai) / 20.0) * Double.random(in: 0.9...1.1)))
            }
        }
    }

    func spawnShooter(patternType: Int, ai: Int, x: Double, y: Double) {
        shooters.append(Shooter(patternType: patternType, ai: ai, x: x, y: y))
        // 2.2.3 oChicasMagicRainbow_Shooter_Step_0: charge cue (simplified).
        FBAudio.shared.playSFX("sfxMagicRainbow_Charge")
    }

    func hit() {
        timesHit += 1
        state.drainPower(powerDrain)
        // 2.2.3 oChicasMagicRainbow_Create_0: fail/drain cue.
        FBAudio.shared.playSFX("sfxBitPunish")
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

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
