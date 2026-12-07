import Foundation

/// Happy Frog (59) - 2.2.3 GML: oHappyFrog_*, oHappyFrogTablet_*.
/// Math tablet threat; solve problems before kill timer. Native simplified:
/// no 3D tablet slide/audio; answer entry + enter; wrong submit reduces time.
final class FBHappyFrogManager {
    static let id = 59

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private(set) var tabletUp = false
    private(set) var killTimer: Double = 999
    private(set) var totalKillTimer: Double = 30
    private(set) var timeToActivate: Double = 58
    private(set) var problem = ""
    private(set) var solution = 0
    private(set) var answerString = ""
    private(set) var pose = 0
    private(set) var frame: Double = 0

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
        let ai = state.aiLevels[Self.id]
        totalKillTimer = 30.0 - 17.0 * Double(ai) / 20.0
        timeToActivate = (58.0 - 36.0 * Double(ai) / 20.0) * Double.random(in: 0.9...1.1)
        killTimer = 999
        pose = 0
        answerString = ""
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }
        frame += dt * 60
        if timeToActivate > 0 {
            timeToActivate -= dt
            if timeToActivate <= 0 {
                initializeProblem()
                tabletUp = true
                killTimer = totalKillTimer
                // 2.2.3 oHappyFrog_*: rumble + tablet open cues (simplified).
                FBAudio.shared.playSFX("sfxHappyFrog_Rumble")
                FBAudio.shared.playSFX("sfxMonitor")
                FBAudio.shared.playSFX("sfxHappyFrogJingle")
            }
        }
        if tabletUp {
            killTimer -= dt
            if killTimer <= 0 { onJumpscare?(Self.id); return }
        }
        // pose escalation simplified
        if tabletUp {
            let total = max(0.001, totalKillTimer)
            if killTimer <= total * 0.5 { pose = max(pose, 1) }
            if killTimer <= total * 0.25 { pose = max(pose, 2) }
            if killTimer <= total * 0.1 { pose = max(pose, 3) }
        }
    }

    func press(_ key: String) {
        guard tabletUp else { return }
        if key == "Enter" { submit(); return }
        if answerString.count < 8 {
            answerString += key
            // 2.2.3 oHappyFrog_*: key select.
            FBAudio.shared.playSFX("sfxClick")
        }
    }

    func backspace() { if !answerString.isEmpty { answerString.removeLast() } }

    func submit() {
        guard tabletUp else { return }
        if answerString == String(solution) {
            tabletUp = false
            killTimer = 999
            answerString = ""
            pose = 0
            timeToActivate = (58.0 - 36.0 * Double(state.aiLevels[Self.id]) / 20.0) * Double.random(in: 0.9...1.1)
            // 2.2.3 oHappyFrog_*: solved cue (voiceline omitted - dynamic).
            FBAudio.shared.playSFX("sfxSparkleImpact")
        } else {
            killTimer -= 2
            pose = min(3, pose + 1)
            answerString = ""
            // 2.2.3 oHappyFrog_*: wrong answer.
            FBAudio.shared.playSFX("sfxError")
        }
    }

    func openTablet() { if isActive { tabletUp = true } }
    func closeTablet() { tabletUp = false }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

    private func initializeProblem() {
        let op = ["+","-","x","/"].randomElement() ?? "+"
        var a = 1, b = 1, sol = 1
        switch op {
        case "+": sol = Int.random(in: 2...9); a = Int.random(in: 1..<sol); b = sol - a
        case "-": a = Int.random(in: 2...9); b = Int.random(in: 1..<a); sol = a - b
        case "x": a = Int.random(in: 2...9); b = Int.random(in: 2...9); sol = a * b
        default: b = Int.random(in: 2...9); sol = Int.random(in: 2...9); a = b * sol
        }
        problem = "\(a) \(op) \(b)"
        solution = sol
        answerString = ""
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
