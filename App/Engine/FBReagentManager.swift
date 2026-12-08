import Foundation

/// The Reagent (84) - 2.2.3 GML: oReagent_*, oWetFloorBot_*.
/// Starts in Dining Room; when active, moves toward a hallway side. A simplified
/// WetFloorBot placed on the correct side blocks it; otherwise, if the matching
/// door is open at kill time, jumpscare. Native port uses a tap-to-toggle
/// wet-floor side instead of 3D drag.
final class FBReagentManager {
    static let id = 84

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private(set) var inHallway = false
    private(set) var side: Int = 0 // -1 left, 1 right, 0 dining
    private(set) var timer: Double = 0
    private(set) var vanishTimer: Double = 0
    private(set) var randomizer: Double = Double.random(in: 0.8...1.2)
    private(set) var wetFloorSide: Int = -1 // -1 left, 1 right (WetFloorBot.Side)
    private(set) var fuzzDegree: Int = 0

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
        inHallway = false
        side = 0
        timer = 0
        vanishTimer = 0
        randomizer = Double.random(in: 0.8...1.2)
        wetFloorSide = Bool.random() ? -1 : 1
        fuzzDegree = 0
        FBAudio.shared.stopSFX("sfxReagentBubbling")
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        if ai <= 0 {
            FBAudio.shared.stopSFX("sfxReagentBubbling")
            return
        }

        let timeToMove = (60.0 - 30.0 * Double(ai) / 20.0) * randomizer

        if !inHallway {
            if side == 0 && (timer / max(0.001, timeToMove)) >= 0.66 {
                if Bool.random() {
                    side = wetFloorSide
                } else {
                    side = -wetFloorSide
                }
                fuzzUp(2)
            }
            if timer >= timeToMove {
                vanishTimer = 1.8
                timer = 0
                inHallway = true
                fuzzUp(2)
                // 2.2.3 oReagent_Step_0: appear + bubbling (gain/pitch simplified match).
                FBAudio.shared.playSFX("sfxReagentAppear")
                FBAudio.shared.playLoopedSFX("sfxReagentBubbling", rate: 0.6, volume: 0.8)
            }
        } else {
            let timeToKill = 32.0 - 16.0 * Double(ai) / 20.0
            if (timer / max(0.001, timeToKill)) >= 0.9 && side == wetFloorSide {
                // Wet floor blocks. block_tokens() simplified no-op.
                vanishTimer = 2.5
                randomizer = Double.random(in: 0.8...1.2)
                inHallway = false
                side = 0
                timer = 0
                fuzzUp(4 + signToBinary(side))
                // 2.2.3 oReagent_Step_0: leave + stop bubbling.
                FBAudio.shared.playSFX("sfxReagentLeave")
                FBAudio.shared.stopSFX("sfxReagentBubbling")
            } else if timer >= timeToKill && !state.doors[signToBinary(side)] {
                FBAudio.shared.stopSFX("sfxReagentBubbling")
                onJumpscare?(Self.id)
                return
            }
        }

        timer += dt

        if vanishTimer > 0 {
            vanishTimer = max(0, vanishTimer - dt)
            if vanishTimer == 0 {
                fuzzUp(!inHallway ? 2 : (4 + signToBinary(side)))
            }
        }
    }

    func toggleWetFloorSide() {
        wetFloorSide = -wetFloorSide
        // 2.2.3 oReagent_Step_0: wet floor bot place/pluck cue (simplified).
        FBAudio.shared.playSFX("sfxPluck")
    }

    var isVisible: Bool {
        guard state.aiLevels[Self.id] > 0, vanishTimer == 0 else { return false }
        return true
    }

    /// GML camera number (1-based) currently receiving Reagent.
    var reagentCamera: Int {
        guard isVisible else { return 0 }
        if !inHallway { return 2 }
        return 4 + signToBinary(side)
    }

    var hallwaySide: Int { inHallway ? side : 0 }

    private func fuzzUp(_ cam: Int) { fuzzDegree = max(fuzzDegree, 1) }

    private func signToBinary(_ s: Int) -> Int { s >= 1 ? 1 : 0 }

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
