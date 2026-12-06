import Foundation

/// Ports a Funtime/Ballora/Helpy group:
/// - Funtime Freddy (27): waits, appears in a hallway, then rushes an open door.
/// - Funtime Foxy (28): has a showtime; the right door must be closed then.
/// - Ballora (29): spawns minireena slices on cameras; all must be cleared.
/// - Helpy (30): periodically creates pop-up distractions.
final class FBCircusAIManager {
    static let funtimeFreddyID = 27
    static let funtimeFoxyID = 28
    static let balloraID = 29
    static let helpyID = 30

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]

    // MARK: Funtime Freddy

    final class FuntimeFreddy {
        var mode = "Waiting"
        var side = -1
        var actualSide = -1
        var frame: Double = 0
        var randomValue = Double.random(in: 0.8...1.2)
        var voiceTimer: Double = 0
    }

    // MARK: Funtime Foxy

    final class FuntimeFoxy {
        var initialized = false
        var showtime: Double = 0
    }

    // MARK: Ballora

    final class Ballora {
        var active = false
        var activationTime: Double = 5
        var targetCam = 1
        var sliceLocations = [Int](repeating: 0, count: 9)
        var slicesFound = 0
        var defeated = false
        var timer: Double = 0
        var jumped = false
    }

    // MARK: Helpy

    final class Helpy {
        var timer: Double = 0
    }

    private let funtimeFreddy = FuntimeFreddy()
    private let funtimeFoxy = FuntimeFoxy()
    private let ballora = Ballora()
    private let helpy = Helpy()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        levels = [:]

        funtimeFreddy.mode = "Waiting"
        funtimeFreddy.frame = 0
        funtimeFreddy.randomValue = Double.random(in: 0.8...1.2)

        funtimeFoxy.initialized = false
        funtimeFoxy.showtime = 0

        ballora.active = false
        ballora.activationTime = 5
        ballora.sliceLocations = [Int](repeating: 0, count: 9)
        ballora.slicesFound = 0
        ballora.defeated = false
        ballora.timer = 0
        ballora.jumped = false

        helpy.timer = 0
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        level(for: Self.funtimeFreddyID) > 0 || level(for: Self.funtimeFoxyID) > 0
            || level(for: Self.balloraID) > 0 || level(for: Self.helpyID) > 0
    }

    // MARK: Update

    func update(dt: TimeInterval, hour: Int, doors: [Bool]) {
        if hour != appliedHour {
            appliedHour = hour
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        }

        updateFuntimeFreddy(dt: dt, doors: doors)
        updateFuntimeFoxy(dt: dt, doors: doors)
        updateBallora(dt: dt)
        updateHelpy(dt: dt)
    }

    // MARK: Funtime Freddy

    private func updateFuntimeFreddy(dt: TimeInterval, doors: [Bool]) {
        let ai = Double(level(for: Self.funtimeFreddyID))
        guard ai > 0 else {
            funtimeFreddy.mode = "Waiting"
            funtimeFreddy.frame = 0
            return
        }

        funtimeFreddy.frame += dt
        switch funtimeFreddy.mode {
        case "Waiting":
            let wait = lerp(60, 20, ai / 20.0) * funtimeFreddy.randomValue / 60.0
            if funtimeFreddy.frame > wait {
                funtimeFreddy.frame = 0
                funtimeFreddy.mode = "Hallway"
                funtimeFreddy.side = Bool.random() ? -1 : 1
                funtimeFreddy.actualSide = Bool.random() ? -1 : 1
                // 2.2.3 oFuntimeFreddy_Step_0: reverb_sound(choose_from_array(SOUND_Appear), ...)
                let appear = ["voc_FuntimeFreddy_Laugh1", "voc_FuntimeFreddy_CountTheWays", "voc_FuntimeFreddy_OverHere"]
                FBAudio.shared.playSFX(appear.randomElement() ?? appear[0])
            }
        case "Hallway":
            let wait = lerp(20, 8, ai / 20.0) / 60.0
            if funtimeFreddy.frame > wait && doorwayAvailable(funtimeFreddy.actualSide, doors: doors) {
                funtimeFreddy.frame = 0
                funtimeFreddy.mode = "Attacking"
                funtimeFreddy.voiceTimer = 1.5
                let index = funtimeFreddy.actualSide < 0 ? 0 : 1
                if index < state.doorOccupant.count {
                    state.doorOccupant[index] = Self.funtimeFreddyID
                }
                // 2.2.3 oFuntimeFreddy_Step_0: choose attack/side voice.
                var attack = ["voc_FuntimeFreddy_BlowOutTheCandles", "voc_FuntimeFreddy_CheckThisOut", "voc_FuntimeFreddy_SeeSomethingCool"]
                if funtimeFreddy.side != funtimeFreddy.actualSide {
                    attack += ["voc_FuntimeFreddy_TakeItAway", "voc_FuntimeFreddy_ASurprise"]
                } else {
                    attack += ["voc_FuntimeFreddy_BigHug", "voc_FuntimeFreddy_HereICome"]
                }
                FBAudio.shared.playSFX(attack.randomElement() ?? attack[0])
            }
        case "Attacking":
            funtimeFreddy.voiceTimer -= dt
            if funtimeFreddy.voiceTimer <= 0 {
                let actualIndex = funtimeFreddy.actualSide < 0 ? 0 : 1
                if actualIndex < doors.count && doors[actualIndex] {
                    // 2.2.3 oFuntimeFreddy_Step_0: block + blocked voice.
                    FBAudio.shared.playSFX("sfxBlock")
                    let blocked = ["voc_FuntimeFreddy_Doh1", "voc_FuntimeFreddy_Doh2", "voc_FuntimeFreddy_ComeOn1", "voc_FuntimeFreddy_ComeOn2", "voc_FuntimeFreddy_Mumbling"]
                    FBAudio.shared.playSFX(blocked.randomElement() ?? blocked[0])
                    blockTokens()
                    if actualIndex < state.doorOccupant.count {
                        state.doorOccupant[actualIndex] = -1
                    }
                    funtimeFreddy.frame = 0
                    funtimeFreddy.mode = "Waiting"
                    funtimeFreddy.randomValue = Double.random(in: 0.8...1.2)
                } else {
                    onJumpscare?(Self.funtimeFreddyID)
                }
            }
        default:
            break
        }
    }

    // MARK: Funtime Foxy

    private func updateFuntimeFoxy(dt: TimeInterval, doors: [Bool]) {
        let ai = Double(level(for: Self.funtimeFoxyID))
        guard ai > 0 else { return }

        if !funtimeFoxy.initialized {
            funtimeFoxy.showtime = state.progress
            delayShowtime(ai: ai)
            funtimeFoxy.initialized = true
        }

        if state.progress >= funtimeFoxy.showtime {
            let autoBlock = !doorwayAvailable(1, doors: doors, allowOccupied: false)
            if doors.indices.contains(1) && (doors[1] || autoBlock) {
                // 2.2.3 oFuntimeFoxy_Step_0: block + blocked sound.
                FBAudio.shared.playSFX("sfxBlock")
                FBAudio.shared.playSFX("sfxCartoonDing")
                blockTokens()
                delayShowtime(ai: ai)
            } else {
                onJumpscare?(Self.funtimeFoxyID)
            }
        }
    }

    private func delayShowtime(ai: Double) {
        var showtime = funtimeFoxy.showtime + (360.0 / ((ai + 10.0) / 4.0)) * Double.random(in: 0.75...1.25)
        showtime = (showtime / 15.0).rounded() * 15.0
        showtime = min(max(showtime, 15), 405)
        funtimeFoxy.showtime = showtime
    }

    // MARK: Ballora

    private func updateBallora(dt: TimeInterval) {
        let ai = Double(level(for: Self.balloraID))
        guard ai > 0 else {
            if ballora.active {
                FBAudio.shared.stopSFX("sfxBalloraWarning")
                FBAudio.shared.stopSFX("sfxBalloraMusicBox")
            }
            ballora.active = false
            return
        }
        if ballora.jumped { return }

        if !ballora.active && state.progress > ballora.activationTime {
            ballora.timer = 0
            ballora.targetCam = Int.random(in: 1...8)
            ballora.sliceLocations = [Int](repeating: 0, count: 9)
            var placed = 0
            while placed < 4 {
                let cam = Int.random(in: 1...8)
                if ballora.sliceLocations[cam] == 0 {
                    ballora.sliceLocations[cam] = 1
                    placed += 1
                }
            }
            ballora.active = true
            ballora.defeated = false
            ballora.slicesFound = 0
            // 2.2.3 oBallora_Step_0: SOUND_MusicBox on activation.
            FBAudio.shared.playSFX("sfxBalloraMusicBox")
        }

        if ballora.active && !ballora.defeated {
            let maxTime = lerp(90, 45, ai / 20.0)
            let before = ballora.timer
            ballora.timer += dt
            // 2.2.3 oBallora_Step_0: warning at (MaxTime - Timer) == 10.
            if before < (maxTime - 10) && ballora.timer >= (maxTime - 10) {
                FBAudio.shared.playSFX("sfxBalloraWarning")
            }
            if ballora.timer > maxTime {
                ballora.jumped = true
                FBAudio.shared.stopSFX("sfxBalloraWarning")
                FBAudio.shared.stopSFX("sfxBalloraMusicBox")
                onJumpscare?(Self.balloraID)
            }
        }
    }

    func clickBallora(gmlCam: Int) -> Bool {
        guard ballora.active && !ballora.defeated else { return false }
        guard ballora.sliceLocations.indices.contains(gmlCam), ballora.sliceLocations[gmlCam] == 1 else { return false }
        ballora.sliceLocations[gmlCam] = 0
        ballora.slicesFound += 1
        // 2.2.3 oBallora_Step_0: minireena click sound.
        let clicks = ["sfxMinireena1", "sfxMinireena2", "sfxMinireena3", "sfxMinireena4"]
        FBAudio.shared.playSFX(clicks[ballora.slicesFound % clicks.count])
        FBAudio.shared.playSFX("sfxCamSwitch")
        blockTokens()
        if !ballora.sliceLocations.contains(1) {
            ballora.defeated = true
            ballora.active = false
            FBAudio.shared.stopSFX("sfxBalloraWarning")
            FBAudio.shared.stopSFX("sfxBalloraMusicBox")
        }
        return true
    }

    var balloraHasSliceOnCam: (Int) -> Bool {
        { cam in
            self.ballora.sliceLocations.indices.contains(cam) && self.ballora.sliceLocations[cam] == 1
        }
    }

    // MARK: Helpy

    private func updateHelpy(dt: TimeInterval) {
        let ai = Double(level(for: Self.helpyID))
        guard ai > 0 else {
            helpy.timer = 0
            return
        }
        let timeToPopup = 20.0 - (ai / 2.0)
        helpy.timer += dt
        if helpy.timer > timeToPopup {
            helpy.timer = 0
            // Native has no popup window system yet; keep the timing parity.
        }
    }

    // MARK: Helpers

    private func doorwayAvailable(_ side: Int, doors: [Bool], allowOccupied: Bool = true) -> Bool {
        let index = side < 0 ? 0 : 1
        if !allowOccupied {
            return index < state.doorOccupant.count && state.doorOccupant[index] == -1
        }
        return index < state.doorOccupant.count && state.doorOccupant[index] == -1
    }

    private func blockTokens() {
        // Native token economy is not wired into this slice.
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * min(max(t, 0), 1)
    }
}
