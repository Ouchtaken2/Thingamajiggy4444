import Foundation

/// Orville (62) - 2.2.3 GML: oOrville_*, oOrville_Animations_*.
/// Remembers a card, then at night end presents choices. Correct -> CardDisappear;
/// wrong -> jumpscare. `jumpscare_at_6AM` when not cardDisappear. Simplified.
final class FBOrvilleManager {
    static let id = 62

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Card { var suit: Int; var rank: Int; var correct: Bool }
    private(set) var cards: [Card] = []
    private(set) var pickACard = false
    private(set) var cardDisappear = false
    private(set) var rememberedSuit = 0
    private(set) var rememberedRank = 0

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
        setupCards()
    }

    func update(dt: TimeInterval, hour: Int, timer: Double) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }
        if !pickACard && timer >= 350 {
            pickACard = true
            let keep = max(1, 6 - max(0, 6 - Int(round(2.0 + 4.0 * Double(ai) / 20.0))))
            cards = Array(cards.prefix(keep)).shuffled()
            // 2.2.3 oOrville_*: appear cue (simplified; no dynamic guess voicelines).
            FBAudio.shared.playSFX("sfxOrvilleAppears")
            FBAudio.shared.playSFX("sfxSwoosh")
        }
    }

    func pickCard(at index: Int) {
        guard pickACard, !cardDisappear, cards.indices.contains(index) else { return }
        if cards[index].correct {
            cardDisappear = true
            pickACard = false
            // 2.2.3 oOrville_Step_1: correct-card sparkle (voiceline omitted - dynamic/reverb).
            FBAudio.shared.playSFX("sfxSparkleImpact")
        } else {
            onJumpscare?(Self.id)
        }
    }

    func jumpscareAt6AM() -> Bool {
        guard state.aiLevels[Self.id] > 0, !cardDisappear, pickACard else { return false }
        onJumpscare?(Self.id)
        return true
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 && !cardDisappear }

    private func setupCards() {
        rememberedSuit = Int.random(in: 0...3)
        rememberedRank = Int.random(in: 0...9)
        let altRank = (rememberedRank + Int.random(in: 1...5)) % 10
        let altSuit = (rememberedSuit + 2) % 4
        let altAltRank = (altRank + Int.random(in: 1...5)) % 10
        cards = [
            Card(suit: rememberedSuit, rank: rememberedRank, correct: true),
            Card(suit: altSuit, rank: rememberedRank, correct: false),
            Card(suit: rememberedSuit, rank: altRank, correct: false),
            Card(suit: altSuit, rank: altRank, correct: false),
            Card(suit: altSuit, rank: altAltRank, correct: false),
            Card(suit: altSuit, rank: rememberedRank, correct: false)
        ].shuffled()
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
