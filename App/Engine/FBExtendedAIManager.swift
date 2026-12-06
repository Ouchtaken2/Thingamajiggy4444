import Foundation

/// Ports a coherent slice of the camera-based "extended" animatronic group:
/// Scrap Baby (35), Sparky (43), Popgoes (45), Electrobab (56) and M.X.E.S. (71).
///
/// These share the controlled-shock defense used by `oCamButtonSpecial`, but each
/// has its own timer/office interaction. The implementation keeps the GML state
/// machines and timer scales, while native audio and point-and-click details are
/// represented as simple state transitions.
final class FBExtendedAIManager {
    static let scrapBabyID = 35
    static let sparkyID = 43
    static let popgoesID = 45
    static let electrobabID = 56
    static let mxesID = 71

    var onJumpscare: ((Int) -> Void)?
    var pendingPowerDrain: Double = 0

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]

    // MARK: Actor state

    final class ScrapBaby {
        var active = false
        var timer: Double = 0
        var waitTime: Double = 0
        var randomValue = Double.random(in: 1.0...1.2)
        var shockTimer: Double = 0
        var poweroutFrames: Double = 0
        var poweroutSoundPlayed = false
        var warning = false
    }

    final class Sparky {
        var active = false
        var currentCam = 1
        var waitTime: Double = 999
        var killTimer: Double = 999
        var randomizer = Double.random(in: 0.8...1.2)
        var shockTimer: Double = 0
        var lastCam = 1
        var shakeSpeed: Double = 0
    }

    final class Popgoes {
        var active = false
        var currentCam = 1
        var targetCam = 1
        var previousTargetCam = 1
        var waitFrame: Double = 0
        var randomizer = Double.random(in: 1.0...1.25)
        var shockTimer: Double = 0
    }

    final class Electrobab {
        var active = false
        var targetCam = 0
        var wireCount = 0
        var wiresToSolve = 0
        var panelOpen = false
        var poweroutFrames: Double = 0
        var warningTimer: Double = 0
        var showWarning = false
        var animation = 0
        var timeToAttack: Double = 0
    }

    final class MXES {
        var active = false
        var speed: Double = 1
        var camWait: Double = 3
        var destinationQueue: [Int] = []
        var currentCam = 0
        var infectedCamera = 0
        var targetCam = 0
        var travelRemaining: Double = 0
        var waitRemaining: Double = 0
        var size: Double = 0
        var sizeSpeed: Double = 0
        var fullSize = false
        var waitTime: Double = 0
        var shocked = false
    }

    private let scrapBaby = ScrapBaby()
    private let sparky = Sparky()
    private let popgoes = Popgoes()
    private let electrobab = Electrobab()
    private let mxes = MXES()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        levels = [:]

        scrapBaby.active = false
        scrapBaby.timer = 0
        scrapBaby.shockTimer = 0
        scrapBaby.poweroutFrames = 0
        scrapBaby.poweroutSoundPlayed = false
        FBAudio.shared.stopSFX("sfxClatter")
        sparky.active = false
        sparky.waitTime = 999
        sparky.killTimer = 999
        sparky.shockTimer = 0
        popgoes.active = false
        popgoes.waitFrame = 0
        popgoes.shockTimer = 0
        electrobab.active = false
        electrobab.wiresToSolve = 0
        electrobab.panelOpen = false
        mxes.active = false
        mxes.waitTime = 0
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        level(for: Self.scrapBabyID) > 0 || level(for: Self.sparkyID) > 0
            || level(for: Self.popgoesID) > 0 || level(for: Self.electrobabID) > 0
            || level(for: Self.mxesID) > 0
    }

    // MARK: Update

    func update(
        dt: TimeInterval,
        hour: Int,
        camUp: Bool,
        cam: Int,
        flashlight: Bool,
        doors: [Bool]
    ) {
        if hour != appliedHour {
            appliedHour = hour
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        }

        let gmlCam = cam + 1
        updateScrapBaby(dt: dt, camUp: camUp, gmlCam: gmlCam)
        updateSparky(dt: dt, camUp: camUp, gmlCam: gmlCam)
        updatePopgoes(dt: dt, gmlCam: gmlCam)
        updateElectrobab(dt: dt, camUp: camUp, gmlCam: gmlCam)
        updateMXES(dt: dt, camUp: camUp, gmlCam: gmlCam, flashlight: flashlight)
    }

    // MARK: Controlled shock

    /// Returns true when the shock was applied to an active threat.
    func controlledShock(gmlCam: Int) -> Bool {
        var shocked = false

        let babyLevel = level(for: Self.scrapBabyID)
        if babyLevel > 0 && scrapBaby.active && gmlCam == 8 && scrapBaby.shockTimer <= 0 {
            scrapBaby.shockTimer = 3
            scrapBaby.timer = 0
            scrapBaby.randomValue = Double.random(in: 1.0...1.2)
            shocked = true
        }

        let sparkyLevel = level(for: Self.sparkyID)
        if sparkyLevel > 0 && sparky.active && gmlCam == sparky.currentCam {
            sparky.shockTimer = 3
            sparky.shakeSpeed = 180
            sparky.killTimer = 999
            // 2.2.3 oCamButtonSpecial_Step_0: Sparky zap sound.
            FBAudio.shared.playSFX("sfxSparkyDie")
            shocked = true
        }

        let popgoesLevel = level(for: Self.popgoesID)
        if popgoesLevel > 0 && popgoes.active && gmlCam == popgoes.currentCam {
            popgoes.shockTimer = 3
            popgoes.previousTargetCam = popgoes.targetCam
            shocked = true
        }

        let mxesLevel = level(for: Self.mxesID)
        if mxesLevel > 0 && mxes.active && gmlCam == mxes.infectedCamera && mxes.infectedCamera > 0 {
            mxes.active = false
            mxes.fullSize = false
            mxes.sizeSpeed = -0.1
            mxes.shocked = true
            mxes.waitTime = lerp(60, 34, Double(mxesLevel) / 20.0) * Double.random(in: 0.8...1.2)
            mxes.destinationQueue = []
            mxes.currentCam = 0
            mxes.infectedCamera = 0
            // 2.2.3 oMXES_Create_0 / oCamButtonSpecial: zap sound.
            FBAudio.shared.playSFX("sfxMXES_Zap")
            shocked = true
        }

        let electrobabLevel = level(for: Self.electrobabID)
        if electrobabLevel > 0 && electrobab.active && gmlCam == electrobab.targetCam && electrobab.wiresToSolve > 0 {
            electrobab.wiresToSolve = 0
            electrobab.panelOpen = false
            electrobab.poweroutFrames = 0
            electrobab.warningTimer = 0
            electrobab.showWarning = false
            electrobab.active = false
            electrobab.timeToAttack = lerp(70, 32, Double(electrobabLevel) / 20.0) * Double.random(in: 0.9...1.1)
            // 2.2.3 oElectrobab_Draw_0: solved/power-restored cue (simplified).
            FBAudio.shared.playSFX("sfxSparkleImpact")
            shocked = true
        }

        return shocked
    }

    // MARK: Scrap Baby

    private func updateScrapBaby(dt: TimeInterval, camUp: Bool, gmlCam: Int) {
        let ai = Double(level(for: Self.scrapBabyID))
        guard ai > 0 else {
            if scrapBaby.active { FBAudio.shared.stopSFX("sfxClatter") }
            scrapBaby.active = false
            return
        }

        let waitTime = 60.0 * lerp(95, 35, ai / 20.0) * scrapBaby.randomValue / 60.0
        if !scrapBaby.active && scrapBaby.shockTimer <= 0 && state.power > 0 {
            scrapBaby.timer += dt
            if scrapBaby.timer > waitTime {
                scrapBaby.active = true
                scrapBaby.timer = waitTime
                scrapBaby.poweroutFrames = 0
                scrapBaby.poweroutSoundPlayed = false
            }
        }

        if scrapBaby.shockTimer > 0 {
            scrapBaby.shockTimer = max(0, scrapBaby.shockTimer - dt)
            if scrapBaby.shockTimer == 0 {
                scrapBaby.active = false
                scrapBaby.timer = 0
                scrapBaby.randomValue = Double.random(in: 1.0...1.2)
                FBAudio.shared.stopSFX("sfxClatter")
            }
        }

        scrapBaby.warning = scrapBaby.active && (scrapBaby.timer - waitTime) > (3.0 + ai / 10.0) && scrapBaby.shockTimer == 0
        if scrapBaby.active && scrapBaby.shockTimer <= 0 {
            // 2.2.3 oScrapBaby_Step_0: clatter while attack is active.
            FBAudio.shared.playLoopedSFX("sfxClatter")
        } else if !scrapBaby.active {
            FBAudio.shared.stopSFX("sfxClatter")
        }
        if scrapBaby.warning {
            pendingPowerDrain += (state.drainRate * 2.0 / 3.0) * dt
        }

        if scrapBaby.active && state.power <= 0 {
            scrapBaby.poweroutFrames += dt * 60.0
            if !scrapBaby.poweroutSoundPlayed {
                // 2.2.3 oScrapBaby_Step_0: powerout run sound.
                FBAudio.shared.playSFX("sfxScrapBabyRun")
                scrapBaby.poweroutSoundPlayed = true
            }
            if scrapBaby.poweroutFrames >= 330 {
                FBAudio.shared.stopSFX("sfxClatter")
                onJumpscare?(Self.scrapBabyID)
            }
        }
        if scrapBaby.active {
            scrapBaby.timer += dt
        }
    }

    // MARK: Sparky

    private func updateSparky(dt: TimeInterval, camUp: Bool, gmlCam: Int) {
        let ai = Double(level(for: Self.sparkyID))
        guard ai > 0 else {
            sparky.active = false
            return
        }

        let spawnTime = lerp(120, 30, ai / 20.0) * sparky.randomizer / 60.0
        let findTime = lerp(60, 25, ai / 20.0) / 60.0
        sparky.waitTime = min(sparky.waitTime, spawnTime)

        if !sparky.active || sparky.shockTimer > 0 {
            sparky.lastCam = gmlCam
        }

        if sparky.waitTime > 0 {
            sparky.waitTime = max(0, sparky.waitTime - dt)
            if sparky.waitTime <= 0 {
                sparky.active = true
                sparky.currentCam = Int.random(in: 1...8)
                sparky.lastCam = gmlCam
                sparky.killTimer = findTime
                sparky.waitTime = 0
                // 2.2.3 oSparky_Step_0: appear cue (simplified, non-positional).
                FBAudio.shared.playSFX("sfxSparkyCue")
            }
        }

        if sparky.active && sparky.waitTime == 0 {
            sparky.killTimer -= dt
            if camUp {
                sparky.killTimer -= dt
            }
            if sparky.killTimer <= 0 {
                onJumpscare?(Self.sparkyID)
            }
        }

        if sparky.shockTimer > 0 {
            sparky.shockTimer = max(0, sparky.shockTimer - dt)
            if sparky.shockTimer == 0 {
                sparky.randomizer = Double.random(in: 0.8...1.2)
                sparky.waitTime = spawnTime * Double.random(in: 0.9...1.1)
            }
        }
    }

    // MARK: Popgoes

    private func updatePopgoes(dt: TimeInterval, gmlCam: Int) {
        let ai = Double(level(for: Self.popgoesID))
        guard ai > 0 else {
            popgoes.active = false
            return
        }

        let waitTime = lerp(120, 40, ai / 20.0) * popgoes.randomizer / 60.0
        let killTime = lerp(60, 20, ai / 20.0) / 60.0

        if popgoes.waitFrame > waitTime / 2.0 && popgoes.targetCam == 1 {
            popgoes.targetCam = [2, 3, 7, 8].randomElement() ?? 2
        }
        if popgoes.waitFrame > waitTime && popgoes.currentCam == 1 {
            popgoes.currentCam = popgoes.targetCam
            popgoes.active = true
            // 2.2.3 oPopgoes_Step_0: movement cue.
            FBAudio.shared.playSFX("sfxPopgoesMove")
        }
        if popgoes.waitFrame > waitTime + killTime {
            onJumpscare?(Self.popgoesID)
        }

        if popgoes.shockTimer > 0 && gmlCam == popgoes.previousTargetCam {
            popgoes.active = false
            if popgoes.shockTimer <= 2.0 / 60.0 {
                popgoes.waitFrame = 0
            }
        }
        if popgoes.shockTimer > 0 {
            popgoes.shockTimer = max(0, popgoes.shockTimer - dt)
            if popgoes.shockTimer <= 0 {
                popgoes.randomizer = Double.random(in: 1.0...1.25)
                popgoes.currentCam = 1
                popgoes.targetCam = 1
                popgoes.waitFrame = 0
            }
        }

        popgoes.waitFrame += dt
    }

    // MARK: Electrobab

    private func updateElectrobab(dt: TimeInterval, camUp: Bool, gmlCam: Int) {
        let ai = Double(level(for: Self.electrobabID))
        guard ai > 0 else {
            electrobab.active = false
            return
        }

        if !electrobab.active {
            electrobab.timeToAttack -= dt
            if electrobab.timeToAttack <= 0 {
                initializeElectrobab(ai: ai)
            }
            if electrobab.panelOpen {
                electrobab.panelOpen = false
                electrobab.poweroutFrames = 0
            }
            return
        }

        // Brightness recovers while the power is out.
        state.baseBrightness = min(1.0, state.baseBrightness + (1.0 / 600.0) * dt * 60.0)
        electrobab.poweroutFrames += dt * 60.0
        if electrobab.poweroutFrames <= 30 {
            if electrobab.poweroutFrames <= 1 {
                // Native has no audio; state transition only.
            }
            state.baseBrightness = Double.random(in: 0.5...2.0)
        }
        if electrobab.poweroutFrames >= 30 {
            state.baseBrightness = state.baseBrightness
        }

        electrobab.warningTimer = (electrobab.warningTimer + dt * 60.0).truncatingRemainder(dividingBy: 60.0)
        electrobab.showWarning = floor(electrobab.warningTimer / 15.0).truncatingRemainder(dividingBy: 2.0) == 1

        if camUp && gmlCam == electrobab.targetCam {
            electrobab.panelOpen = true
        } else if electrobab.panelOpen {
            electrobab.panelOpen = false
            if electrobab.wiresToSolve <= 0 {
                electrobab.targetCam = 0
            }
        }
    }

    private func initializeElectrobab(ai: Double) {
        let wireCount = Int(floor(lerp(2, 5, ai / 20.0)))
        electrobab.wireCount = max(2, wireCount)
        electrobab.wiresToSolve = electrobab.wireCount
        electrobab.panelOpen = false
        electrobab.poweroutFrames = 0
        electrobab.warningTimer = 15
        electrobab.showWarning = false
        electrobab.animation = Int.random(in: 0...2)

        var target = Int.random(in: 1...8)
        while target == 6 {
            target = Int.random(in: 1...8)
        }
        electrobab.targetCam = target
        electrobab.active = true
        electrobab.timeToAttack = lerp(70, 32, ai / 20.0) * Double.random(in: 0.9...1.1)
        // 2.2.3 oElectrobab_Create_0: powerout on appear (simplified).
        FBAudio.shared.playSFX("sfxPowerDown")
    }

    // MARK: M.X.E.S.

    private func updateMXES(dt: TimeInterval, camUp: Bool, gmlCam: Int, flashlight: Bool) {
        let ai = Double(level(for: Self.mxesID))
        guard ai > 0 else {
            mxes.active = false
            return
        }

        if !mxes.active {
            mxes.waitTime -= dt
            if mxes.waitTime <= 0 {
                startupMXES(ai: ai)
            }
            return
        }

        if mxes.waitRemaining > 0 {
            mxes.waitRemaining = max(0, mxes.waitRemaining - dt)
            if mxes.waitRemaining == 0 {
                if mxes.destinationQueue.isEmpty {
                    // Reached the office.
                    onJumpscare?(Self.mxesID)
                    mxes.active = false
                    return
                }
                setDestinationMXES()
            }
            return
        }

        if mxes.travelRemaining > 0 {
            mxes.travelRemaining = max(0, mxes.travelRemaining - dt)
            if mxes.travelRemaining == 0 {
                mxes.currentCam = mxes.targetCam
                mxes.infectedCamera = mxes.targetCam
                mxes.waitRemaining = mxes.camWait
                mxes.sizeSpeed = 0.2
                // 2.2.3 oMXES_Step_0: fall cue on camera arrival.
                FBAudio.shared.playSFX("sfxMXES_Fall")
            }
        }
    }

    private func startupMXES(ai: Double) {
        mxes.speed = lerp(1, 2, ai / 20.0)
        mxes.camWait = lerp(3, 1, ai / 20.0)
        mxes.active = true
        let initialCamera = [3, 8, 7].randomElement() ?? 3
        let endCamera = [4, 5].randomElement() ?? 4
        let midCamera = (endCamera == 5) ? ([2, 6].randomElement() ?? 2) : 2
        mxes.destinationQueue = [endCamera, midCamera, 1, initialCamera]
        mxes.size = 0
        mxes.sizeSpeed = 0.5
        mxes.fullSize = true
        // 2.2.3 oMXES_Create_0: rise cue on startup.
        FBAudio.shared.playSFX("sfxMXES_Rise")
        setDestinationMXES()
    }

    private func setDestinationMXES() {
        guard let next = mxes.destinationQueue.popLast() else {
            mxes.targetCam = -1
            mxes.travelRemaining = 1.0 / max(0.1, mxes.speed)
            mxes.waitRemaining = 0
            return
        }
        mxes.targetCam = next
        mxes.travelRemaining = 1.0 / max(0.1, mxes.speed)
        mxes.waitRemaining = 0
        mxes.infectedCamera = 0
    }

    // MARK: Helpers

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * min(max(t, 0), 1)
    }
}
