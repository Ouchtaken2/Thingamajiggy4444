import Foundation

/// Spring-Bonnie (86) - 2.2.3 GML: oSpringBonnie_*, oSpringBonnie_Ball_*.
/// Camera collectible balls; turn around and throw collected balls to lower aggro
/// before kill timer. Native simplified: no 3D body/arm rig, no audio; tap ball
/// to collect, turnaround throw button.
final class FBSpringBonnieManager {
    static let id = 86

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Ball { var camera: Int; var collected = false } // camera GML 1-based
    private(set) var balls: [Ball] = []
    private(set) var ballz = 0
    private(set) var waitForFlip = true
    private(set) var mode = 0 // 0 rising, 1 angry, 2 hit
    private(set) var aggro: Double = -0.5
    private(set) var killFrames: Double = 0
    private(set) var hitFrames: Double = 0
    private(set) var timeToTop: Double = 30
    private(set) var hitsToBottom: Double = 2
    private(set) var timeToKill: Double = 10
    private var ambiencePlaying = false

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
        FBAudio.shared.stopSFX("sfxSpringBonnieAmbience")
        ambiencePlaying = false
    }

    func update(dt: TimeInterval, hour: Int, camUp: Bool, currentCam: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else {
            balls = []
            if ambiencePlaying { FBAudio.shared.stopSFX("sfxSpringBonnieAmbience"); ambiencePlaying = false }
            return
        }
        if !ambiencePlaying {
            // 2.2.3 oSpringBonnie_Create_0: ambience loop (gain simplified).
            FBAudio.shared.playLoopedSFX("sfxSpringBonnieAmbience")
            ambiencePlaying = true
        }

        timeToTop = 30.0 - 14.0 * Double(ai) / 20.0
        hitsToBottom = 2.0 + 4.0 * Double(ai) / 20.0
        timeToKill = 10.0 - 5.0 * Double(ai) / 20.0

        if camUp && waitForFlip {
            waitForFlip = false
            let count = Int(24.0 - 8.0 * Double(ai) / 20.0)
            var cams = (0..<40).map { ($0 % 8) + 1 }.shuffled()
            for i in 0..<count {
                let cam = i < cams.count ? cams[i] : (i % 8) + 1
                balls.append(Ball(camera: cam))
            }
        }
        if !camUp {
            waitForFlip = true
            balls = []
        }

        if hitFrames > 0 && mode != 2 { mode = 2 }
        else if hitFrames <= 0 && mode == 2 { mode = 0 }
        else if hitFrames <= 0 && aggro >= 1 && mode != 1 { mode = 1 }
        if mode == 1 { killFrames += dt }
        if killFrames > timeToKill {
            FBAudio.shared.stopSFX("sfxSpringBonnieAmbience")
            ambiencePlaying = false
            onJumpscare?(Self.id)
            return
        }
        if mode == 0 && aggro < 1 { aggro += dt / max(0.001, timeToTop) }

        hitFrames -= dt * 60
        // remove collected dissipated balls
        balls.removeAll { $0.collected }
    }

    func collectBall(onCamera gmlCam: Int) {
        guard let i = balls.firstIndex(where: { $0.camera == gmlCam && !$0.collected }) else { return }
        balls[i].collected = true
        ballz += 1
        // 2.2.3 oSpringBonnie_Ball_*: click/collect cues.
        let hits = ["sfxPunch1", "sfxPunch2", "sfxPunch3"]
        FBAudio.shared.playSFX(hits.randomElement() ?? hits[0])
        FBAudio.shared.playSFX("sfxBitCollect")
    }

    func collectNextBall(currentCam gmlCam: Int) {
        collectBall(onCamera: gmlCam)
    }

    func throwBall(turnaroundAccessible: Bool) {
        guard turnaroundAccessible, ballz > 0 else { return }
        hitFrames = 60
        mode = 2
        aggro -= 1.0 / max(0.001, hitsToBottom)
        killFrames = 0
        ballz -= 1
        if aggro <= 0 { aggro = -0.5 }
        // 2.2.3 oSpringBonnie_*: hurt on hit (simplified).
        FBAudio.shared.playSFX("sfxSpringBonnieHurt")
    }

    func ballsOnCamera(_ gmlCam: Int) -> [Ball] { balls.filter { $0.camera == gmlCam && !$0.collected } }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

    private func reset() {
        balls = []
        ballz = 0
        waitForFlip = true
        mode = 0
        aggro = -0.5
        killFrames = 0
        hitFrames = 0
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
