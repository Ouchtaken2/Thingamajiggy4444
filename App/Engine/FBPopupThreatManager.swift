import Foundation
import CoreGraphics

/// Ports schedule-driven popup/window threats from the 2.2.3 export:
/// Dreadbear (38, simplified window candy mechanic) and LolzHax (39, summon menu).
final class FBPopupThreatManager {
    static let dreadbearID = 38
    static let lolzhaxID = 39

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    // MARK: Dreadbear (38) - simplified from oDreadbear_*
    // Core mechanic: appears at center window, demands one of two candies.
    // Player clicks correct candy bowl before patience runs out; wrong candy = jumpscare.

    enum DreadbearMode { case wait, rise, active, fed, retreat }

    struct Dreadbear {
        var mode: DreadbearMode = .wait
        var patience: Double = 10
        var desiredCandy: Int = 0 // 0 left, 1 right
        var bubbleVisible = false
        var jawOffset: Double = 0
        var frame: Double = 0
    }

    private(set) var dreadbear = Dreadbear()

    // MARK: LolzHax (39) - simplified from oLolzHax_*
    // Once per activation, shows 3 summon choices; picking one activates that ID.

    struct LolzHax {
        var started = false
        var finished = false
        var delay: Double = 0.5
        var timer: Double = 10
        var summonList: [Int] = []
        var selectionMade = false
        var fadeOut = false
        var yOffset: Double = -300
    }

    private(set) var lolzhax = LolzHax()

    // MARK: Lifecycle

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
        dreadbear = Dreadbear()
        lolzhax = LolzHax()
    }

    func level(for id: Int) -> Int { state.aiLevels[id] }

    func update(dt: TimeInterval, hour: Int, windowAvailable: Bool) {
        applySchedule(upToHour: hour)
        updateDreadbear(dt: dt, windowAvailable: windowAvailable)
        updateLolzHax(dt: dt)
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        if isCustomNight {
            appliedHour = hour
            return
        }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels {
            state.aiLevels[id] = max(state.aiLevels[id], value)
        }
        appliedHour = hour
    }

    // MARK: Dreadbear

    private func updateDreadbear(dt: TimeInterval, windowAvailable: Bool) {
        let ai = state.aiLevels[Self.dreadbearID]
        guard ai > 0 else {
            if dreadbear.mode != .wait { dreadbear = Dreadbear() }
            return
        }
        dreadbear.frame += dt * 60
        switch dreadbear.mode {
        case .wait:
            dreadbear.patience -= dt
            if dreadbear.patience <= 0 {
                if windowAvailable && state.windowOccupant < 0 {
                    dreadbear.mode = .rise
                    dreadbear.desiredCandy = Int.random(in: 0...1)
                    dreadbear.patience = max(3.0, 10.0 - Double(ai) / 4.0)
                    state.windowOccupant = Self.dreadbearID
                    dreadbear.bubbleVisible = true
                    // 2.2.3 oDreadbear_Step_0: creak on rise (simplified).
                    FBAudio.shared.playSFX("sfxEndoCreak")
                } else {
                    dreadbear.patience = 1.0
                }
            }
        case .rise:
            dreadbear.jawOffset += (4 - dreadbear.jawOffset) * 0.1
            if dreadbear.frame.truncatingRemainder(dividingBy: 30) < 1 {
                dreadbear.mode = .active
                // 2.2.3 oDreadbear_Step_0: slam on arrive (simplified).
                FBAudio.shared.playSFX("sfxMetalSlam")
            }
        case .active:
            dreadbear.patience -= dt
            if dreadbear.patience <= 0 {
                FBAudio.shared.playSFX("sfxWindowScare")
                onJumpscare?(Self.dreadbearID)
                dreadbear.mode = .wait
                if state.windowOccupant == Self.dreadbearID { state.windowOccupant = -1 }
            }
        case .fed:
            dreadbear.patience -= dt
            dreadbear.jawOffset += (-4 - dreadbear.jawOffset) * 0.2
            if dreadbear.patience <= 0 {
                dreadbear.mode = .retreat
                dreadbear.patience = 0.5
            }
        case .retreat:
            dreadbear.patience -= dt
            if dreadbear.patience <= 0 {
                if state.windowOccupant == Self.dreadbearID { state.windowOccupant = -1 }
                dreadbear = Dreadbear()
                dreadbear.patience = max(4.0, Double(round((750.0 / (Double(ai) + 10.0)) * Double.random(in: 0.75...1.25))) / 60.0)
            }
        }
    }

    /// Click candy bowl: side 0 = left, 1 = right. Returns true if consumed.
    func clickCandy(side: Int) -> Bool {
        guard dreadbear.mode == .active, state.aiLevels[Self.dreadbearID] > 0 else { return false }
        if side == dreadbear.desiredCandy {
            dreadbear.mode = .fed
            dreadbear.patience = 0.7
            dreadbear.bubbleVisible = false
            // 2.2.3 oDreadbear_*: eat on correct candy (simplified; no fed voiceline).
            FBAudio.shared.playSFX("sfxEat")
            return true
        } else {
            if state.windowOccupant == Self.dreadbearID { state.windowOccupant = -1 }
            dreadbear.mode = .wait
            FBAudio.shared.playSFX("sfxWindowScare")
            onJumpscare?(Self.dreadbearID)
            return true
        }
    }

    var dreadbearActive: Bool {
        let m = dreadbear.mode
        return state.aiLevels[Self.dreadbearID] > 0 && (m == .rise || m == .active || m == .fed)
    }
    var dreadbearDesiredCandy: Int { dreadbear.desiredCandy }
    var dreadbearBubbleVisible: Bool { dreadbear.bubbleVisible }

    // MARK: LolzHax

    private func updateLolzHax(dt: TimeInterval) {
        let ai = state.aiLevels[Self.lolzhaxID]
        guard ai > 0, ai != 21 else {
            if ai == 21 { handleLolzHaxChallenge(dt: dt) }
            return
        }
        if lolzhax.finished { return }
        if lolzhax.delay > 0 {
            lolzhax.delay -= dt
            return
        }
        if !lolzhax.started {
            lolzhax.summonList = generateSummonList()
            if lolzhax.summonList.isEmpty {
                lolzhax.finished = true
                return
            }
            lolzhax.started = true
        }
        if lolzhax.selectionMade {
            lolzhax.yOffset += ((-360 - lolzhax.yOffset) * 0.2) * 0.05 * 60 * dt
            if lolzhax.yOffset < -300 {
                lolzhax.finished = true
            }
            return
        }
        lolzhax.yOffset += ((0 - lolzhax.yOffset) * 0.1) * 0.2 * 60 * dt
        if lolzhax.timer > 0 {
            lolzhax.timer -= dt
            if lolzhax.timer <= 0, !lolzhax.summonList.isEmpty {
                // Auto-pick middle/random fallback (index 2 in GML) when timer expires.
                let pick = lolzhax.summonList.count > 2 ? lolzhax.summonList[2] : lolzhax.summonList[0]
                selectLolzHax(pick)
            }
        }
    }

    private var challengeTimer: Double = 0
    private var challengeArray: [Int] = []
    private var challengeInit = false

    private func handleLolzHaxChallenge(dt: TimeInterval) {
        if !challengeInit {
            challengeInit = true
            challengeArray = (0...90).filter { state.aiLevels[$0] == 0 && $0 != Self.lolzhaxID }.shuffled()
        }
        challengeTimer -= dt
        if challengeTimer <= 0, !challengeArray.isEmpty {
            challengeTimer = 60
            let n = min(3, challengeArray.count)
            for _ in 0..<n {
                let summon = challengeArray.removeLast()
                state.aiLevels[summon] = 20
            }
        }
    }

    private func generateSummonList() -> [Int] {
        var summonables: [Int] = []
        for i in 0...46 {
            if i == Self.lolzhaxID { continue }
            if state.aiLevels[i] <= 0 {
                summonables.append(i)
            }
        }
        summonables.shuffle()
        return Array(summonables.prefix(3))
    }

    func selectLolzHax(_ id: Int) {
        guard lolzhax.started, !lolzhax.selectionMade, !lolzhax.finished else { return }
        let ai = max(1, state.aiLevels[Self.lolzhaxID])
        state.aiLevels[id] = max(state.aiLevels[id], ai)
        lolzhax.selectionMade = true
        lolzhax.fadeOut = true
    }

    func clickLolzHax(at point: CGPoint, in panel: CGRect) -> Bool {
        guard lolzhaxVisible, !lolzhax.selectionMade else { return false }
        let list = lolzhax.summonList
        guard !list.isEmpty else { return false }
        let tileW: CGFloat = 48
        let startX = panel.minX + 12
        let startY = panel.minY + 60
        for (i, id) in list.enumerated() {
            let r = CGRect(x: startX + CGFloat(i) * tileW, y: startY, width: 44, height: 44)
            if r.contains(point) {
                selectLolzHax(id)
                return true
            }
        }
        return false
    }

    var lolzhaxVisible: Bool {
        let ai = state.aiLevels[Self.lolzhaxID]
        return ai > 0 && ai != 21 && lolzhax.started && !lolzhax.finished
    }
    var lolzhaxPanelRect: CGRect { CGRect(x: 160, y: 90, width: 320, height: 170) }
    var lolzhaxSummonList: [Int] { lolzhax.summonList }
    var lolzhaxTimer: Double { lolzhax.timer }
}
