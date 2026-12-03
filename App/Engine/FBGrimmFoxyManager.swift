import Foundation

/// Grimm Foxy (64) - 2.2.3 GML: oGrimmFoxy_*.
/// Simplified no-blinds adaptation. `flashed` = flashlight when simplified blinds open.
final class FBGrimmFoxyManager {
    static let id = 64
    var onJumpscare: ((Int) -> Void)?
    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private(set) var attackDegree: Double = 0
    private(set) var animMode = "Approach"
    private(set) var flashed = false

    func configure(night: FBNight, difficulty: Int) {
        switch night { case .number(let v): nightNumber = max(1, v); case .mode: nightNumber = 5 }
        self.difficulty = max(1, difficulty); appliedHour = -1
        attackDegree = Double.random(in: 0...0.1); animMode = "Approach"
    }
    func update(dt: TimeInterval, hour: Int, flashlight: Bool) {
        applySchedule(upToHour: hour); let ai = state.aiLevels[Self.id]; guard ai > 0 else { return }
        let blindsOpen = true // simplified no native blinds
        flashed = flashlight && blindsOpen
        let step = dt * 60.0
        let timeToWindow = 50.0 - 25.0 * Double(ai) / 20.0
        let timeWindowToKill = 10.0 - 5.0 * Double(ai) / 20.0
        if flashed && animMode != "Scared" { animMode = "Scared" }
        if !flashed && animMode == "Scared" { animMode = "Approach" }
        if flashed {
            attackDegree = min(max(attackDegree - 0.5 / (60.0 * 1.25), 0), 1)
        } else {
            let time = animMode == "Approach" ? timeToWindow : timeWindowToKill
            attackDegree += 1.0 / (60.0 * time)
            if attackDegree >= 1.5 { onJumpscare?(Self.id); return }
        }
        if attackDegree >= 1 && animMode == "Approach" { animMode = "Readying" }
    }
    var isActive: Bool { state.aiLevels[Self.id] > 0 }
    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }; appliedHour = hour
    }
}
