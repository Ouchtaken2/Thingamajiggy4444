import Foundation

/// Archie (81) - 2.2.3 GML: oArchie_*, oArchie_Machine_*.
/// Freddy-or-Not console. Turnaround machine opens guessing panel; identify the
/// hidden animatronic within limited guesses before 6AM. Native simplified:
/// pool from FBAnimatronicData, no full gender/color/mechanics grid UI.
final class FBArchieManager {
    static let id = 81

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Guess {
        var id: Int
        var correct: Bool
        var higherValue: Bool // hidden answer has higher salvage than guess
    }

    private(set) var tabletUp = false
    private(set) var guessingMode = false
    private(set) var guesses: [Guess] = []
    private(set) var guessesAllowed = 6
    private(set) var answer = 0
    private(set) var sorterArray: [Int] = []
    private(set) var exclusionList: [Int] = []
    private(set) var wonGame = false
    private(set) var gamesLeft = 1
    private(set) var failFrames = -1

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
        initialize()
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }
        if !wonGame, !tabletUp { /* idle */ }
        if failFrames >= 0 {
            failFrames += 1
            if failFrames >= 150 { onJumpscare?(Self.id) }
        }
    }

    func openMachine(turnaroundAccessible: Bool) {
        guard isActive, turnaroundAccessible, !wonGame else { return }
        tabletUp = true
        state.panelUp = true
        // 2.2.3 oArchie_*: open cue.
        FBAudio.shared.playSFX("sfxControlPanel_Open")
    }

    func closeMachine() {
        guard tabletUp else { return }
        tabletUp = false
        state.panelUp = false
        guessingMode = false
        FBAudio.shared.playSFX("sfxControlPanel_Close")
    }

    func makeGuess(_ id: Int) {
        guard !wonGame, guessesAllowed > 0, !exclusionList.contains(id) else { return }
        let correct = id == answer
        let answerValue = FBAnimatronicData.byID[answer]?.salvage ?? 0
        let guessValue = FBAnimatronicData.byID[id]?.salvage ?? 0
        guesses.append(Guess(id: id, correct: correct, higherValue: answerValue > guessValue))
        exclusionList.append(id)
        guessesAllowed -= 1
        guessingMode = false
        // 2.2.3 oArchie_*: select/submit cue.
        FBAudio.shared.playSFX("sfxControlPanel_Select")
        if correct {
            wonGame = true
            gamesLeft = max(0, gamesLeft - 1)
            FBAudio.shared.playSFX("sfxControlPanel_TaskDone")
            FBAudio.shared.playSFX("sfxSparkleImpact")
            FBAudio.shared.playSFX("sfxChildrenCheering")
        } else if guessesAllowed == 0 {
            failFrames = 0
            FBAudio.shared.playSFX("sfxBitExplosion")
        }
    }

    func jumpscareAt6AM() -> Bool {
        guard state.aiLevels[Self.id] > 0, !wonGame else { return false }
        onJumpscare?(Self.id)
        return true
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

    private func initialize() {
        let ai = state.aiLevels[Self.id]
        let poolSize = min(90, max(5, Int(ceil(Double(ai) * 5) / 5.0) * 5))
        sorterArray = FBAnimatronicData.all.map { $0.id }.filter { $0 >= 0 }.sorted()
        if sorterArray.count > poolSize { sorterArray = Array(sorterArray.prefix(poolSize)) }
        answer = sorterArray.randomElement() ?? 0
        guesses = []
        exclusionList = []
        wonGame = false
        guessesAllowed = 6
        failFrames = -1
        let ns = max(1.0, state.nightSpeedup)
        gamesLeft = max(1, Int(ceil(3.0 / ns)))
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
