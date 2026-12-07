import Foundation

/// Funtime Chica (118) - 2.2.3 GML: oFuntimeChica_Create_0 + salvage schedule.
/// Simplified schedule-driven active flag. No Funtime Chica full mechanics.
final class FBFuntimeChicaManager {
    static let id = 118
    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1
    private(set) var willKill = false

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let v): nightNumber = max(1, v); isCustomNight = false
        case .mode(let m): nightNumber = 5; isCustomNight = (m == "Custom")
        }
        self.difficulty = max(1, difficulty); appliedHour = -1
    }
    func update(dt: TimeInterval, hour: Int) { applySchedule(upToHour: hour) }
    var isActive: Bool { state.aiLevels[Self.id] > 0 }
    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        if isCustomNight { appliedHour = hour; return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }; appliedHour = hour
    }
}
