import Foundation

/// Batch of 5 schedule-driven animatronics, simplified native adaptations.
/// Reads FBNightSchedule; no copying GML verbatim. No audio/no 3D rig.
/// IDs: Deedee 51, Chica's Magic Rainbow 52, Ennard 53, Happy Frog 59, Orville 62.
final class FBScheduleOnlyGroupManager {
    static let deedeeID = 51
    static let rainbowID = 52
    static let ennardID = 53
    static let happyFrogID = 59
    static let orvilleID = 62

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

    var activeIDs: [Int] {
        [Self.deedeeID, Self.rainbowID, Self.ennardID, Self.happyFrogID, Self.orvilleID].filter { isActive($0) }
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }
}
