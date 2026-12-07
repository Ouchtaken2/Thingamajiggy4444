import Foundation

/// Blank (80) - 2.2.3 GML: oBlank_*, oBlank_PaperStack_*.
/// Back-office paper stack; turnaround drawing pages. Simplified native: no
/// canvas tracing pixels; submit pages with score, finish all pages before 6AM.
/// Unrated at 6AM -> jumpscare.
final class FBBlankManager {
    static let id = 80

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private(set) var totalPages = 6
    private(set) var pagesCompleted = 0
    private(set) var totalScore: Double = 50
    private(set) var visualScore: Double = 50
    private(set) var paperUp = false
    private(set) var rated = false
    private(set) var pagesShuffled: [Int] = []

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
        reset()
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }
        totalPages = max(1, Int((6.0 / max(1.0, state.nightSpeedup)).rounded()))
        visualScore += (totalScore - visualScore) / 5.0 * dt * 60.0
        if !paperUp { paperUp = false }
        // AI 21 hard mode simplified: temperature pressure + score drain.
        if ai == 21 {
            state.temperature += dt / 30.0
            totalScore -= dt * (100.0 / 3600.0) // ~0.02777/frame at 60fps
            if totalScore <= 0 { onJumpscare?(Self.id) }
        }
    }

    func openPaper(turnaroundAccessible: Bool) {
        guard isActive, turnaroundAccessible, !rated else { return }
        paperUp = true
        state.panelUp = true
        // 2.2.3 oBlank_PaperStack_*: paper cue.
        FBAudio.shared.playSFX("sfxPaperFlip")
    }

    func closePaper() {
        guard paperUp else { return }
        paperUp = false
        state.panelUp = false
        FBAudio.shared.playSFX("sfxPaperFlip")
    }

    /// Simplified drawing submission. `score` 0...100; no canvas trace matching.
    func submitPage(score: Double = 50.0) {
        guard paperUp, !rated else { return }
        totalScore = min(100, max(0, totalScore * 0.5 + score * 0.5))
        pagesCompleted += 1
        paperUp = false
        // 2.2.3 oBlank_*: submit quality cue (simplified threshold).
        if score >= 80 {
            FBAudio.shared.playSFX("sfxSparkleImpact")
        } else if score >= 40 {
            FBAudio.shared.playSFX("sfxBitCollect")
        } else {
            FBAudio.shared.playSFX("sfxBitFail")
        }
        if pagesCompleted >= totalPages {
            rated = true
            state.panelUp = false
        }
        if state.aiLevels[Self.id] == 21 {
            state.temperature = 0
            if pagesCompleted >= totalPages { /* timer advance simplified */ }
        }
    }

    func jumpscareAt6AM() -> Bool {
        guard state.aiLevels[Self.id] > 0, !rated else { return false }
        onJumpscare?(Self.id)
        return true
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

    private func reset() {
        let ai = state.aiLevels[Self.id]
        totalPages = max(1, Int((6.0 / max(1.0, state.nightSpeedup)).rounded()))
        pagesCompleted = 0
        totalScore = 50
        visualScore = 50
        paperUp = false
        rated = false
        let count = ai == 21 ? 15 : 6
        pagesShuffled = Array(0..<count).shuffled()
        if ai == 21 { totalPages = 15 }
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
