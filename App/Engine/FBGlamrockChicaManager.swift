import Foundation

/// Glamrock Chica (69) - 2.2.3 GML: oGlamrockChica_*.
/// Window occupant; once visible, requests random toppings. Turn around and
/// assemble a matching pizza; correct -> satisfied leave, wrong -> jumpscare.
/// Kill timer before submission -> jumpscare. Native simplified: no 3D pizza
/// drag; turnaround panel, tap topping + submit.
final class FBGlamrockChicaManager {
    static let id = 69

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private(set) var active = false
    private(set) var satisfied = false
    private(set) var hungry = false
    private(set) var killTimer: Double = 999
    private(set) var maxKillTimer: Double = 25
    private(set) var waitTime: Double = 0
    private(set) var frame: Int = 0
    private(set) var requestedToppings: [Int] = []
    private(set) var selectedToppings: [Int] = []
    private(set) var toppingBins: Int = 4
    private(set) var toppingCount: Int = 2
    private(set) var randomizer: Double = Double.random(in: 0.8...1.2)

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
        resetTimer()
        FBAudio.shared.stopSFX("sfxRoxyAmbience")
    }

    func update(dt: TimeInterval, hour: Int, camUp: Bool, windowAvailable: Bool) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        maxKillTimer = 25.0 - 10.0 * Double(ai) / 20.0
        toppingCount = max(0, Int(ceil(5.0 * Double(ai) / 20.0)))
        toppingBins = 4 + max(0, Int(3.0 * Double(ai) / 20.0))

        guard ai > 0 else { return }

        if active {
            if satisfied {
                frame += 1
                if frame >= 120 {
                    active = false
                    satisfied = false
                    resetTimer()
                    if state.windowOccupant == Self.id { state.windowOccupant = -1 }
                }
            } else {
                if frame < 60 {
                    // entrance
                } else {
                    if hungry == false && frame == 60 {
                        hungry = true
                        killTimer = maxKillTimer
                        var req = Array(0..<toppingBins)
                        while req.count > toppingCount { req.remove(at: Int.random(in: 0..<req.count)) }
                        requestedToppings = req.shuffled()
                        selectedToppings = []
                        // 2.2.3 oGlamrockChica_Step_0: look/ambience cues (simplified).
                        FBAudio.shared.playSFX("sfxWhipCrack")
                        FBAudio.shared.playLoopedSFX("sfxRoxyAmbience")
                    }
                    killTimer -= dt * (camUp ? 0.5 : 1.0)
                    if killTimer <= 0 {
                        FBAudio.shared.stopSFX("sfxRoxyAmbience")
                        onJumpscare?(Self.id)
                        return
                    }
                }
                frame += 1
            }
        } else {
            waitTime += dt
            let timeToAppear = (78.0 - 40.0 * Double(ai) / 20.0) * randomizer
            if waitTime >= timeToAppear && windowAvailable {
                active = true
                satisfied = false
                hungry = false
                frame = 0
                killTimer = 999
                requestedToppings = []
                selectedToppings = []
                state.windowOccupant = Self.id
                // 2.2.3 oGlamrockChica_Step_0: creak on appear.
                FBAudio.shared.playSFX("sfxEndoCreak")
            }
        }
    }

    func toggleTopping(_ index: Int) {
        guard hungry, active, !satisfied else { return }
        if let i = selectedToppings.firstIndex(of: index) {
            selectedToppings.remove(at: i)
        } else {
            selectedToppings.append(index)
        }
    }

    func addNextTopping() {
        guard hungry, active, !satisfied else { return }
        for t in requestedToppings where !selectedToppings.contains(t) {
            selectedToppings.append(t)
            return
        }
    }

    func clearPizza() { selectedToppings = [] }

    func submitPizza() {
        guard hungry, active, !satisfied else { return }
        let req = Set(requestedToppings)
        let sel = Set(selectedToppings)
        if req == sel {
            satisfied = true
            hungry = false
            frame = 0
            // block_tokens() simplified no-op.
            // 2.2.3 oGlamrockChica_Create_0: stop ambience + complete (voicelines omitted).
            FBAudio.shared.stopSFX("sfxRoxyAmbience")
            FBAudio.shared.playSFX("sfxRoxyComplete")
        } else {
            FBAudio.shared.stopSFX("sfxRoxyAmbience")
            onJumpscare?(Self.id)
        }
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 && active }

    private func resetTimer() {
        randomizer = Double.random(in: 0.8...1.2)
        waitTime = 0
        hungry = false
        requestedToppings = []
        selectedToppings = []
    }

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
