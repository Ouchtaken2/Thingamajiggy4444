import Foundation

/// Ennard (53) - 2.2.3 GML: oEnnard_*, oEnnard_VentCrawler_*, oEnnard_Jumpscarer_*.
/// Vent-wire spawner. Simplified native: no 3D wires/audio; simplified crawler
/// spawn timing and kill hook. No copying GML verbatim.
final class FBEnnardManager {
    static let id = 53

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Crawler { var ventX: Int; var ventY: Int; var waitTime: Double; var dangling = false }
    private(set) var crawlers: [Crawler] = []
    private(set) var spawnTimer: Double = 0
    private(set) var wiresSpawned = 0
    private(set) var lastSpawnPoint = 1
    private(set) var randomizer: Double = Double.random(in: 0.85...1.15)
    private var staticPlaying = false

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
        crawlers = []; spawnTimer = 0; wiresSpawned = 0; lastSpawnPoint = 1
        if staticPlaying { FBAudio.shared.stopSFX("sfxSalvageGarble"); staticPlaying = false }
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else {
            if staticPlaying { FBAudio.shared.stopSFX("sfxSalvageGarble"); staticPlaying = false }
            return
        }
        if !staticPlaying {
            // 2.2.3 oEnnard_Create_0: static loop (gain simplified).
            FBAudio.shared.playLoopedSFX("sfxSalvageGarble")
            staticPlaying = true
        }

        let shift = [0.9, 0.2, 1.6][wiresSpawned % 3]
        let spawnTime = (28.0 - 16.0 * Double(ai) / 20.0) * randomizer * shift
        if spawnTimer >= spawnTime {
            lastSpawnPoint = (lastSpawnPoint + 1) % 3
            let ventX = (lastSpawnPoint - 1) * 2
            crawlers.append(Crawler(ventX: ventX, ventY: -1, waitTime: 1.0))
            wiresSpawned += 1
            spawnTimer = 0
            randomizer = Double.random(in: 0.85...1.15)
            // 2.2.3 oEnnard_Step_0: squeak cue.
            FBAudio.shared.playSFX("sfxVentSqueak")
        }
        spawnTimer += dt

        for i in crawlers.indices.reversed() {
            crawlers[i].waitTime -= dt
            if crawlers[i].waitTime <= 0 {
                crawlers[i].ventY += 1
                crawlers[i].waitTime = 1.0
                if crawlers[i].ventY > 1 && !crawlers[i].dangling {
                    crawlers[i].dangling = true
                    // simplified dangler/jumpscare hook
                    FBAudio.shared.stopSFX("sfxSalvageGarble")
                    staticPlaying = false
                    onJumpscare?(Self.id)
                    crawlers.remove(at: i)
                }
            }
        }
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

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
