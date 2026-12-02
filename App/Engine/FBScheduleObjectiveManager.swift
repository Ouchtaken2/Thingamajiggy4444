import Foundation

/// Ports schedule-driven objective/overlay animatronics from the 2.2.3 export:
/// Toy Freddy (6), Circus Baby (26) and Malhare (37).
///
/// - Toy Freddy: beat target minigame hi-scores before 6 AM or be jumpscared.
/// - Circus Baby: find and click all Bidybabs on cameras before 6 AM.
/// - Malhare: limited monitor flips; at zero, the camera is disabled.
///
/// All three read `FBNightSchedule` and route end-of-night kills through the
/// office `jumpscare_at_6AM` check.
final class FBScheduleObjectiveManager {
    static let toyFreddyID = 6
    static let circusBabyID = 26
    static let malhareID = 37

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    // MARK: Toy Freddy (oToyFreddy_*)

    struct ToyFreddy {
        var active = true
        var beatenScores: [Bool] = [Bool](repeating: false, count: 16)
        var beatenAmount: Int = 0
        var jumpscared = false
        var rushTo6AM = false
    }

    private(set) var toyFreddy = ToyFreddy()

    // MARK: Circus Baby / Bidybabs (oBaby_*, oBidybab_*)

    struct Bidybab {
        let camera: Int          // 1-based GML camera
        let babID: Int           // 0...3 within camera
        let spriteIndex: Int     // index into sBidybabs
    }

    struct CircusBaby {
        var initialized = false
        var bidybabs: [Bidybab] = []
        var jumpscared = false
    }

    private(set) var circusBaby = CircusBaby()

    // MARK: Malhare (oMalhare_*)

    struct Malhare {
        var flipsLeft: Int = 999
        var show: Bool = false
        /// Set by camera transition hook; draw layer can show the countdown.
        var lastFlipPlayed: Bool = false
    }

    private(set) var malhare = Malhare()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1

        toyFreddy = ToyFreddy()
        circusBaby = CircusBaby()
        malhare = Malhare()
    }

    func resetForNight() {
        appliedHour = -1
        toyFreddy = ToyFreddy()
        circusBaby = CircusBaby()
        malhare = Malhare()
    }

    func level(for id: Int) -> Int { state.aiLevels[id] }

    // MARK: Update

    func update(dt: TimeInterval, hour: Int, camUp: Bool, cam: Int) {
        applySchedule(upToHour: hour)
        updateToyFreddy()
        updateCircusBaby()
        updateMalhare(dt: dt, camUp: camUp)
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels {
            state.aiLevels[id] = max(state.aiLevels[id], value)
        }
        appliedHour = hour
    }

    // MARK: Toy Freddy

    /// get_toyfreddy_scores(arg0) / calc_high_score(arg0,arg1,arg2) from MinigameData.gml.
    private func toyFreddyScores(ai: Int) -> [Int] {
        let a = Double(ai) / max(1.0, state.nightSpeedup)
        func calc(_ base: Double, _ top: Double) -> Int {
            var v = a
            if v == 21 { v = 10 }
            v /= 20.0
            return Int((base + (top - base) * v).rounded())
        }
        var t = [Int](repeating: 0, count: 16)
        t[0] = calc(120, 45)
        t[1] = calc(5, 25)
        t[2] = calc(0, 100)
        t[3] = calc(10, 30)
        t[4] = calc(360, 60)
        t[5] = calc(5, 25)
        t[6] = calc(10, 30)
        t[7] = 360
        t[8] = calc(5, 20)
        t[9] = calc(50, 200)
        t[10] = calc(20, 100)
        t[11] = calc(5, 25)
        t[12] = calc(5, 30)
        t[13] = calc(5, 60)
        t[14] = calc(50, 250)
        t[15] = calc(50, 400)
        return t
    }

    private func updateToyFreddy() {
        let ai = state.aiLevels[Self.toyFreddyID]
        guard toyFreddy.active, ai > 0 else { return }
        let targets = toyFreddyScores(ai: ai)
        let timerBased: Set<Int> = [0, 4, 7]
        for i in 0..<min(targets.count, toyFreddy.beatenScores.count) {
            if toyFreddy.beatenScores[i] { continue }
            let hi = i < state.hiScores.count ? state.hiScores[i] : 0
            let target = targets[i]
            let beaten: Bool
            if timerBased.contains(i) {
                beaten = target > hi
            } else {
                beaten = target < hi
            }
            if beaten {
                toyFreddy.beatenScores[i] = true
                toyFreddy.beatenAmount += 1
            }
        }
        let done = (ai <= 20 && toyFreddy.beatenAmount > 0) || (ai == 21 && toyFreddy.beatenAmount >= 8)
        if done {
            toyFreddy.active = false
            if ai == 21 {
                toyFreddy.rushTo6AM = true
            }
        }
    }

    /// oToyFreddy jumpscare_at_6AM: if still active at 6 AM, jumpscare.
    func toyFreddyJumpscareAt6AM() -> Bool {
        let ai = state.aiLevels[Self.toyFreddyID]
        guard !toyFreddy.jumpscared, toyFreddy.active, ai > 0 else { return false }
        toyFreddy.jumpscared = true
        onJumpscare?(Self.toyFreddyID)
        return true
    }

    // MARK: Circus Baby

    private func updateCircusBaby() {
        let ai = state.aiLevels[Self.circusBabyID]
        guard ai > 0 else { return }
        if !circusBaby.initialized {
            var locations = [Bool](repeating: false, count: 32)
            let amount = ai
            var placed = 0
            var guardCounter = 0
            while placed < amount && guardCounter < 500 {
                let dest = Int.random(in: 0..<32)
                guardCounter += 1
                if locations[dest] { continue }
                locations[dest] = true
                let camera = (dest / 4) + 1 // 1-based GML camera
                let babID = dest % 4
                circusBaby.bidybabs.append(Bidybab(camera: camera, babID: babID, spriteIndex: dest))
                placed += 1
            }
            circusBaby.initialized = true
        }
    }

    /// Click handler for camera view. Returns true if a bidybab was removed.
    func clickBidybab(gmlCam: Int) -> Bool {
        let ai = state.aiLevels[Self.circusBabyID]
        guard ai > 0 else { return false }
        if let idx = circusBaby.bidybabs.firstIndex(where: { $0.camera == gmlCam }) {
            circusBaby.bidybabs.remove(at: idx)
            return true
        }
        return false
    }

    /// oBaby jumpscare_at_6AM: if any bidybabs remain, jumpscare.
    func circusBabyJumpscareAt6AM() -> Bool {
        let ai = state.aiLevels[Self.circusBabyID]
        guard !circusBaby.jumpscared, ai > 0, !circusBaby.bidybabs.isEmpty else { return false }
        circusBaby.jumpscared = true
        onJumpscare?(Self.circusBabyID)
        return true
    }

    var bidybabsLeft: Int { circusBaby.bidybabs.count }
    var circusBabyActive: Bool { state.aiLevels[Self.circusBabyID] > 0 && circusBaby.initialized }

    // MARK: Malhare

    private func updateMalhare(dt: TimeInterval, camUp: Bool) {
        let ai = state.aiLevels[Self.malhareID]
        guard ai > 0 else {
            malhare.flipsLeft = 999
            malhare.show = false
            return
        }
        let cap = Int(ceil((35.0 - Double(ai / 2)) / max(1.0, state.nightSpeedup)))
        malhare.flipsLeft = min(malhare.flipsLeft, cap)
        if ai == 21 {
            malhare.flipsLeft = min(malhare.flipsLeft, 1)
            // oMalhare_Step_0: AI 21 slowly refunds power while camera is up.
            if camUp {
                state.addPower((dt * 60.0) / 360.0)
            }
        }
        if !camUp {
            malhare.show = false
        }
    }

    /// Hook from office when monitor goes up. Mirrors oCamera_Draw_77 Malhare block.
    func onCameraFlipUp() {
        let ai = state.aiLevels[Self.malhareID]
        guard ai > 0, !malhare.show else { return }
        malhare.flipsLeft -= 1
        malhare.show = true
    }

    /// Returns true when camera should be forcibly disabled (FlipsLeft <= 0 and cam not up).
    func shouldDisableCamera(camUp: Bool) -> Bool {
        let ai = state.aiLevels[Self.malhareID]
        return ai > 0 && malhare.flipsLeft <= 0 && !camUp
    }

    var malhareFlipsLeft: Int { malhare.flipsLeft }
    var malhareActive: Bool { state.aiLevels[Self.malhareID] > 0 }
}
