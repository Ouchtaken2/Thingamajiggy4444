import Foundation

/// Schedule-only group: Ennard 53.
/// Other schedule-driven simplified animatronics have separate managers.
final class FBScheduleOnlyGroupManager {
    static let ennardID = 53

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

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
    }

    func update(dt: TimeInterval, hour: Int) { applySchedule(upToHour: hour) }

    func isActive(_ id: Int) -> Bool { state.aiLevels[id] > 0 }

    var activeIDs: [Int] { isActive(Self.ennardID) ? [Self.ennardID] : [] }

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
