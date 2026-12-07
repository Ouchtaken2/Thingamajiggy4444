import Foundation

/// Trash Gang (57) - 2.2.3 GML: oTrashGang_*.
/// Simplified no-inventory adaptation: periodically spawns junk count.
final class FBTrashGangManager {
    static let id = 57
    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1
    private(set) var junkSpawned = 0
    private(set) var spawnCooldown: Double = 5

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let v): nightNumber = max(1, v); isCustomNight = false
        case .mode(let m): nightNumber = 5; isCustomNight = (m == "Custom")
        }
        self.difficulty = max(1, difficulty); appliedHour = -1
    }
    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour); let ai = state.aiLevels[Self.id]; guard ai > 0 else { return }
        if spawnCooldown > 0 { spawnCooldown -= dt * 60; return }
        if junkSpawned < Int(ceil(Double(ai) / 5.0)) {
            junkSpawned += 1; spawnCooldown = 5
            // 2.2.3 oTrashGang_Step_0: clatter on spawn (simplified).
            FBAudio.shared.playSFX("sfxTrashGang_Clatter")
        }
    }
    var isActive: Bool { state.aiLevels[Self.id] > 0 }
    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        if isCustomNight { appliedHour = hour; return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }; appliedHour = hour
    }
}
