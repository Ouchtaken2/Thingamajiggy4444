import Foundation

/// Schedule-only group: Chica's Magic Rainbow 52, Ennard 53.
/// Deedee 51 -> `FBDeedeeManager`; Happy Frog 59 -> `FBHappyFrogManager`; Orville 62 -> `FBOrvilleManager`.
final class FBScheduleOnlyGroupManager {
    static let rainbowID = 52
    static let ennardID = 53

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
    }

    func isActive(_ id: Int) -> Bool { state.aiLevels[id] > 0 }

    var activeIDs: [Int] { [Self.rainbowID, Self.ennardID].filter { isActive($0) } }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }
}
