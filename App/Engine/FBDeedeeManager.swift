import Foundation

/// Deedee (51) - 2.2.3 GML: oDeedee_*.
/// Fishing-line attack that steals tokens when active. Simplified native: no 3D
/// rig/audio; HP 3; `global.MonitorSystem == Shop` special hit not applicable.
final class FBDeedeeManager {
    static let id = 51

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    private(set) var active = false
    private(set) var waitTime: Double = 0
    private(set) var attackFrame: Double = -999
    private(set) var splashed = false
    private(set) var fishingLineY: Double = 80
    private(set) var fishingLineSpeed: Double = 0
    private(set) var reelSpeed: Double = 0
    private(set) var stealFlipFlop = true
    private(set) var tokensDrained = 0
    private(set) var hp = 1
    private(set) var randomizer: Double = Double.random(in: 0.85...1.15)

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        initialize()
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }

        let timeToWait = (58.0 - 30.0 * Double(ai) / 20.0) * randomizer
        let targetReelSpeed = 1.0 + 1.5 * Double(ai) / 20.0
        let step = dt * 60.0

        if waitTime > timeToWait && !active && state.tokens >= 5 {
            attack(ai: ai)
        }

        if active {
            if attackFrame < 0 {
                fishingLineY += fishingLineSpeed * step
                if fishingLineY > 350 && !splashed { splashed = true }
                fishingLineSpeed += ((350 - fishingLineY) * 0.1 - fishingLineSpeed) * 0.2 * step
            } else {
                fishingLineY -= reelSpeed * step
                if fishingLineY < 318 {
                    fishingLineY += 64
                    if stealFlipFlop { stealToken() }
                    stealFlipFlop.toggle()
                }
                reelSpeed += ((targetReelSpeed - reelSpeed) / 20.0) * step
            }
        }

        attackFrame += step
        waitTime += dt
    }

    func hit() {
        guard active else { return }
        hp -= 1
        if hp <= 0 {
            waitTime = 0
            active = false
            state.tokens = max(0, state.tokens)
        }
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 && active }

    private func attack(ai: Int) {
        initialize()
        active = true
        attackFrame = -120.0 + 30.0 * Double(ai) / 20.0 // lerp(-120,-90,ai/20)
        hp = 3
    }

    private func stealToken() {
        if state.tokens - 1 < 0 { onJumpscare?(Self.id); return }
        state.tokens -= 1
        tokensDrained += 1
    }

    private func initialize() {
        randomizer = Double.random(in: 0.85...1.15)
        fishingLineY = 80
        fishingLineSpeed = 0
        attackFrame = -999
        splashed = false
        reelSpeed = 0
        stealFlipFlop = true
        tokensDrained = 0
        hp = 1
        active = false
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }
}
