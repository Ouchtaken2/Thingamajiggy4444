import Foundation

/// Ports hallway/door pressure threats from 2.2.3 export:
/// Big Top (75, oBigTop_* simplified) and Ralph (88, oRalph_*).
final class FBHallwayManager {
    static let bigTopID = 75
    static let ralphID = 88

    var onJumpscare: ((Int, Int) -> Void)? // (id, side)
    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    // MARK: Big Top (75) - simplified door-pry

    struct BigTop {
        var active = false
        var side: Int = -1 // -1 left, 1 right
        var yOffset: Double = 32
        var ySpeed: Double = 0
        var frame: Double = 0
        var stage: String = "Idle" // Idle, Lower, Upward, Settle, Attacking, Retreat
        var randomizer: Double = Double.random(in: 0.8...1.2)
        var killFrames: Double = 0
    }
    private(set) var bigTop = BigTop()

    // MARK: Ralph (88) - camera path

    struct Ralph {
        var progress: Double = 0
        var stage: Int = 0
        var currentCam: Int = 8 // GML 1-based cam
        var freezeFrames: Double = 0
    }
    private(set) var ralph = Ralph()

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
        bigTop = BigTop()
        ralph = Ralph()
        FBAudio.shared.stopSFX("sfxBigTopMusicBox")
    }

    func update(dt: TimeInterval, hour: Int, camUp: Bool, cam: Int) {
        applySchedule(upToHour: hour)
        updateBigTop(dt: dt)
        updateRalph(dt: dt, camUp: camUp, cam: cam)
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

    // MARK: Big Top

    private func updateBigTop(dt: TimeInterval) {
        let ai = state.aiLevels[Self.bigTopID]
        let step = dt * 60.0
        bigTop.frame += step
        if !bigTop.active {
            guard ai > 0 else { return }
            let timeToAttack = (45.0 - 20.0 * Double(ai) / 20.0) * bigTop.randomizer
            if bigTop.frame / 60.0 > timeToAttack {
                // find available doorway
                let candidates = [ -1, 1 ].filter { side in
                    state.doorOccupant[side < 0 ? 0 : 1] < 0
                }
                if let side = candidates.randomElement() {
                    bigTop.active = true
                    bigTop.side = side
                    bigTop.stage = "Lower"
                    bigTop.frame = 0
                    bigTop.yOffset = 32
                    bigTop.ySpeed = 0
                    state.doorOccupant[side < 0 ? 0 : 1] = Self.bigTopID
                    // 2.2.3 oBigTop_Step_0: creak on appear (simplified).
                    FBAudio.shared.playSFX("sfxEndoCreak")
                }
            }
            return
        }

        let sideIdx = bigTop.side < 0 ? 0 : 1
        switch bigTop.stage {
        case "Lower":
            bigTop.yOffset += ((150 - bigTop.yOffset) / 12.0) * step
            if bigTop.frame >= 30 {
                bigTop.stage = "Upward"
                bigTop.frame = 0
                bigTop.ySpeed = 0
            }
        case "Upward":
            bigTop.ySpeed -= 5.0 * step * 0.2
            bigTop.yOffset += bigTop.ySpeed * step * 0.2
            if bigTop.yOffset < 0 {
                bigTop.stage = "Settle"
                bigTop.yOffset = 0
                bigTop.frame = 0
                // 2.2.3 oBigTop_Step_0: slam on impact (simplified).
                FBAudio.shared.playSFX("sfxMetalSlam")
            }
        case "Settle":
            bigTop.yOffset += ((0 - bigTop.yOffset) / 5.0) * step
            if abs(bigTop.yOffset) < 1 {
                bigTop.yOffset = 0
                bigTop.stage = "Attacking"
                bigTop.killFrames = 0
                bigTop.ySpeed = 0
                // 2.2.3 oBigTop_Step_0: music box while attacking (simplified).
                FBAudio.shared.playLoopedSFX("sfxBigTopMusicBox")
            }
        case "Attacking":
            let killTime = 14.0 - 6.0 * Double(ai) / 20.0
            // Player pushes by pressing door button on that side (handled via pushBigTop).
            bigTop.yOffset = max(bigTop.yOffset + (bigTop.ySpeed - 1.0) * dt * 60.0 * 0.05, 0)
            bigTop.ySpeed *= pow(0.75, step)
            if bigTop.yOffset > 200 {
                bigTop.stage = "Retreat"
                bigTop.frame = 0
                bigTop.randomizer = Double.random(in: 0.8...1.2)
                state.doors[sideIdx] = true
                FBAudio.shared.stopSFX("sfxBigTopMusicBox")
            }
            bigTop.killFrames += (bigTop.yOffset == 0 ? dt : dt)
            if bigTop.killFrames > killTime {
                FBAudio.shared.stopSFX("sfxBigTopMusicBox")
                onJumpscare?(Self.bigTopID, bigTop.side)
                bigTop.active = false
                if state.doorOccupant[sideIdx] == Self.bigTopID { state.doorOccupant[sideIdx] = -1 }
            }
        case "Retreat":
            bigTop.yOffset += 5.0 * step
            if bigTop.frame > 30 {
                if state.doorOccupant[sideIdx] == Self.bigTopID { state.doorOccupant[sideIdx] = -1 }
                bigTop = BigTop()
            }
        default:
            break
        }
    }

    /// Call when player presses door button for a side; pushes Big Top up if attacking that side.
    func pushBigTop(side: Int) -> Bool {
        guard bigTop.active, bigTop.stage == "Attacking" else { return false }
        let s = side == 0 ? -1 : 1
        guard s == bigTop.side else { return false }
        bigTop.ySpeed += 6.0
        return true
    }

    var bigTopActive: Bool { bigTop.active && state.aiLevels[Self.bigTopID] > 0 }

    // MARK: Ralph (88)

    private let ralphCamByStage: [Int: Int] = [0:8,1:7,2:7,3:1,4:1,5:2,6:2,7:5,8:5]

    private func updateRalph(dt: TimeInterval, camUp: Bool, cam: Int) {
        let ai = state.aiLevels[Self.ralphID]
        guard ai > 0 else { ralph.progress = 0; return }
        let targStage = Int(floor(pow(ralph.progress, 1.5) * 9.0))
        if ralph.stage != targStage {
            // 2.2.3 oRalph_Step_0: move moan (simplified random pick).
            let moans = ["sfxRalphMoan_Far1", "sfxRalphMoan_Far2", "sfxRalphMoan_Close"]
            FBAudio.shared.playSFX(moans.randomElement() ?? moans[0])
            if targStage >= 9 {
                if !state.doors[1] {
                    onJumpscare?(Self.ralphID, 1)
                    return
                }
                ralph.progress = 0.6
                ralph.stage = 0
                ralph.currentCam = 8
            } else {
                ralph.stage = targStage
                ralph.currentCam = ralphCamByStage[targStage] ?? 8
            }
        }
        let viewedCam = cam + 1
        if camUp && viewedCam == ralph.currentCam {
            ralph.freezeFrames = 6.0 - 2.0 * Double(ai) / 20.0
        }
        let timeToRightDoor = (100.0 - 20.0 * Double(ai) / 20.0) * (3.0 / max(1.0, state.nightSpeedup))
        if ralph.freezeFrames <= 0 {
            ralph.progress += dt / max(1.0, timeToRightDoor)
        }
        ralph.freezeFrames -= dt
    }

    var ralphActive: Bool { state.aiLevels[Self.ralphID] > 0 }
    var ralphCamera: Int { ralph.currentCam } // GML 1-based
}
