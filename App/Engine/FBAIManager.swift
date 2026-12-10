import Foundation

/// Camera numbering used by the camera UI and the animatronic radar.
/// FNAF-style order matches the 2.2.2 `radar_draw` calls in oCamButton.
enum FBCamera: Int, CaseIterable {
    case showStage = 0
    case diningArea = 1
    case pirateCove = 2
    case leftHall = 3
    case rightHall = 4
    case backstage = 5
    case kitchen = 6
    case restrooms = 7

    var title: String {
        switch self {
        case .showStage: return "SHOW STAGE"
        case .diningArea: return "DINING AREA"
        case .pirateCove: return "PIRATE COVE"
        case .leftHall: return "WEST HALL"
        case .rightHall: return "EAST HALL"
        case .backstage: return "BACKSTAGE"
        case .kitchen: return "KITCHEN"
        case .restrooms: return "RESTROOMS"
        }
    }
}

/// One 2.2.2 animatronic instance. The fields mirror the Create events of
/// oFreddy, oBonnie, oChica, oFoxy and oGoldenFreddy.
final class FBActor {
    let id: Int
    var stage: String
    var side: Int
    var frame: Double
    var randomValue: Double
    var phase: Double = 0
    var mode: String = "Wait"
    var timer: Double = 0
    var alpha: Double = 1

    init(id: Int, stage: String, side: Int, randomValue: Double) {
        self.id = id
        self.stage = stage
        self.side = side
        self.frame = 0
        self.randomValue = randomValue
    }
}

/// Ports the core hallway AI layer from oCamera_Step_1 (hourly difficulty),
/// oFreddy_Step_0, oBonnie_Step_0, oChica_Step_0, oFoxy_Step_0 and
/// oGoldenFreddy_Step_0. Only the five original characters are simulated;
/// the remaining 140 entries in FBAnimatronicData are data-table ready.
final class FBAIManager {

    private let state = FBGameState.shared

    var onJumpscare: ((Int) -> Void)?
    var pendingPowerDrain: Double = 0
    private(set) var actors: [Int: FBActor] = [:]

    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]
    private var freezeRemaining: Double = 0
    private var timeSinceFlipped: Double = 0

    private static let coreIDs = [0, 1, 2, 3, 4]

    // Hourly values come from FBNightSchedule (shared with the vent and window
    // managers), so night 6 and the corrected night-5 hour 4 entries apply here
    // as well. `ai_set` is max-only; FBNightSchedule accumulates that.

    // MARK: Lifecycle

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
        levels = [:]
        actors = [:]
        freezeRemaining = 0
        timeSinceFlipped = 0
        pendingPowerDrain = 0
        // Custom night uses player-selected AI levels; do not wipe them.
        if !isCustomNight {
            for id in Self.coreIDs where state.aiLevels.indices.contains(id) {
                state.aiLevels[id] = 0
            }
        }
    }

    func level(for id: Int) -> Int {
        levels[id] ?? 0
    }

    /// oCamera_Step_0: Usage is driven by the player's devices; the AI itself
    /// only adds the Foxy block power spike and jumpscare calls.
    func update(
        dt: TimeInterval,
        hour: Int,
        camUp: Bool,
        cam: Int,
        doors: [Bool],
        maskDown: Bool
    ) {
        applyLevelsIfNeeded(hour: hour)

        if !camUp {
            timeSinceFlipped += dt
        } else {
            timeSinceFlipped = 0
            freezeRemaining = 0
        }

        // Iterate a snapshot so actor creation inside applyLevelsIfNeeded does
        // not invalidate the dictionary we are walking.
        for id in Self.coreIDs {
            guard let actor = actors[id], level(for: id) > 0 else { continue }
            switch id {
            case 0: updateFreddy(actor, camUp: camUp, doors: doors)
            case 1: updateWalker(actor, id: 1, rightSide: false, camUp: camUp, doors: doors)
            case 2: updateWalker(actor, id: 2, rightSide: true, camUp: camUp, doors: doors)
            case 3: updateFoxy(actor, dt: dt, camUp: camUp, cam: cam, doors: doors)
            case 4: updateGoldenFreddy(actor, dt: dt, maskDown: maskDown)
            default: break
            }
        }
    }

    /// Golden Freddy reacts to the monitor flipping down, not to a frame tick.
    func monitorDidChange(up: Bool, maskDown: Bool) {
        guard let golden = actors[4] else { return }
        if up {
            if golden.mode == "Wait" { golden.mode = "WaitForCam" }
            return
        }
        guard golden.mode == "WaitForCam" else { return }
        let ai = Double(level(for: 4))
        let roll = Double.random(in: 1...20)
        if roll <= ai && !maskDown {
            golden.mode = "Active"
            golden.timer = 2
            golden.alpha = 1
            FBAudio.shared.playSFX("sfxGoldenFreddyGiggle")
        } else {
            golden.mode = "WaitForCam"
        }
    }

    // MARK: Query helpers for rendering

    func actors(on camera: Int) -> [FBActor] {
        Self.coreIDs.compactMap { id -> FBActor? in
            guard let actor = actors[id], level(for: id) > 0,
                  Self.camera(for: actor) == camera else { return nil }
            return actor
        }
    }

    func cameraSpriteSet(_ id: Int) -> String {
        switch id {
        case 0: return "camFreddy"
        case 1: return "camBonnie"
        case 2: return "camChica"
        case 3: return "camFoxy"
        default: return "camFreddy"
        }
    }

    func radarSpriteSet(_ id: Int) -> String {
        switch id {
        case 0: return "radarFreddy"
        case 1: return "radarBonnie"
        case 2: return "radarChica"
        case 3: return "radarFoxy"
        default: return "radarFreddy"
        }
    }

    func jumpscareSpriteSet(_ id: Int) -> String {
        switch id {
        case 0: return "jumpFreddy"
        case 1: return "jumpBonnie"
        case 2: return "jumpChica"
        case 3: return "jumpFoxy"
        default: return "jumpFreddy"
        }
    }

    // MARK: AI step implementations

    private func updateFreddy(_ actor: FBActor, camUp: Bool, doors: [Bool]) {
        actor.frame += 1
        let wait = waitTime(for: actor)

        switch actor.stage {
        case "ShowStage":
            if actor.frame > wait {
                actor.side = Bool.random() ? -1 : 1
                // 2.2.3 oFreddy_Step_0 `ShowStage` `sfxSteps` `volume=.5`; `SOUND_Laugh1` unregistered.
                FBAudio.shared.playSFX("sfxSteps", volume: 0.5)
                reset(actor, to: "DiningArea")
            }
        case "DiningArea":
            if actor.frame > wait {
                // `simple_sound(sfxSteps,...,0.5)`.
                FBAudio.shared.playSFX("sfxSteps", volume: 0.5)
                reset(actor, to: "Hallway")
            }
        case "Hallway":
            if actor.frame > wait {
                // `simple_sound(sfxSteps,...,1)`.
                FBAudio.shared.playSFX("sfxSteps", volume: 1.0)
                reset(actor, to: "Doorway")
            }
        case "Doorway":
            if actor.frame == 1 {
                // `SOUND_Laugh2`, `simple_sound(...,0.8)`.
                FBAudio.shared.playSFX("sfxFreddyLaugh2", volume: 0.8)
            }
            if actor.frame > wait || (camUp && actor.frame > 180) {
                reset(actor, to: "Kill")
            }
            let index = Self.doorIndex(actor.side)
            if !Self.doorwayAvailable && actor.frame > 5 { actor.frame -= 1 }
            if doors[index] { reset(actor, to: "Blocked") }
        case "Blocked":
            if actor.frame >= 30 {
                if doors[Self.doorIndex(actor.side)] {
                    FBAudio.shared.playSFX("sfxBlock")
                    reset(actor, to: "ShowStage")
                } else {
                    actor.stage = "Doorway"
                    actor.frame = 120
                }
            }
        case "Kill":
            if actor.frame > 30 { onJumpscare?(0) }
        default:
            reset(actor, to: "ShowStage")
        }
    }

    /// Bonnie and Chica share one state machine; only their side and camera
    /// differ. oBonnie uses TransitionA/B/C and oChica is the same shape.
    private func updateWalker(
        _ actor: FBActor,
        id: Int,
        rightSide: Bool,
        camUp: Bool,
        doors: [Bool]
    ) {
        actor.frame += 1
        let wait = waitTime(for: actor)
        let index = rightSide ? 1 : 0

        switch actor.stage {
        case "ShowStage":
            if actor.frame > wait {
                // 2.2.3 oBonnie/oChica: simple_sound(SOUND_Steps, ...)
                FBAudio.shared.playSFX("sfxSteps", volume: 0.5)
                reset(actor, to: "TransitionA")
            }
        case "TransitionA":
            if actor.frame > 180 { reset(actor, to: "DiningArea") }
        case "DiningArea":
            if actor.frame > wait {
                FBAudio.shared.playSFX("sfxSteps", volume: 0.75)
                reset(actor, to: "TransitionB")
            }
        case "TransitionB":
            if actor.frame > 180 { reset(actor, to: "Hallway") }
        case "Hallway":
            if actor.frame > wait {
                FBAudio.shared.playSFX("sfxSteps", volume: 1.0)
                reset(actor, to: "TransitionC")
            }
        case "TransitionC":
            if actor.frame > 180 {
                // 2.2.3 oBonnie/oChica: Growl on Doorway entry.
                FBAudio.shared.playSFX("sfxGrowl", volume: 1.0)
                reset(actor, to: "Doorway")
            }
        case "Doorway":
            if actor.frame > wait || (camUp && actor.frame > 150) {
                reset(actor, to: "Kill")
            }
            if !Self.doorwayAvailable && actor.frame > 5 { actor.frame -= 1 }
            if doors[index] { reset(actor, to: "Blocked") }
        case "Blocked":
            if actor.frame >= 30 {
                if doors[index] {
                    FBAudio.shared.playSFX("sfxBlock", volume: 1.0)
                    reset(actor, to: "ShowStage")
                } else {
                    actor.stage = "Doorway"
                    actor.frame = 120
                }
            }
        case "Kill":
            if actor.frame > 30 {
                if doors[index] {
                    FBAudio.shared.playSFX("sfxBlock", volume: 1.0)
                    reset(actor, to: "ShowStage")
                } else {
                    onJumpscare?(id)
                }
            }
        default:
            reset(actor, to: "ShowStage")
        }
    }

    private func updateFoxy(
        _ actor: FBActor,
        dt: TimeInterval,
        camUp: Bool,
        cam: Int,
        doors: [Bool]
    ) {
        let ai = Double(level(for: 3))
        let waitSeconds = 360 - (ai * 15)
        let viewerSlow = 1.0 / 90.0
        let normalSpeed = 1.0 / 60.0

        if actor.mode == "Wait" {
            if camUp && cam == FBCamera.pirateCove.rawValue {
                freezeRemaining = 6 - (3 * min(1, ai / 20))
            } else if freezeRemaining > 0 {
                freezeRemaining -= dt
            } else {
                actor.phase += ((camUp || cam == FBCamera.pirateCove.rawValue)
                    ? viewerSlow : normalSpeed)
            }
            actor.phase = max(0, actor.phase)
            if actor.phase >= waitSeconds && Self.doorwayAvailable && state.doorOccupant[0] == -1 {
                actor.mode = "Run"
                actor.phase = 0
                state.doorOccupant[0] = 3
                // 2.2.3 oFoxy_Step_0 `SOUND_Run` `simple_sound(...,1.5)`.
                FBAudio.shared.playSFX("sfxFoxyRun", volume: 1.5)
            }
        } else {
            actor.phase += dt
            if actor.phase >= 1.5 {
                if doors[0] {
                    // `simple_sound(sfxBlock,...,1)`.
                    FBAudio.shared.playSFX("sfxBlock", volume: 1.0)
                    pendingPowerDrain += 1
                    actor.phase = 0
                    actor.mode = "Wait"
                    if state.doorOccupant[0] == 3 { state.doorOccupant[0] = -1 }
                } else {
                    if state.doorOccupant[0] == 3 { state.doorOccupant[0] = -1 }
                    onJumpscare?(3)
                }
            }
        }
    }

    private func updateGoldenFreddy(_ actor: FBActor, dt: TimeInterval, maskDown: Bool) {
        if actor.mode == "Active" {
            if actor.timer > 0 { actor.timer -= dt }
            if maskDown {
                actor.mode = "Fadeout"
            } else if actor.timer <= 0 {
                onJumpscare?(4)
            }
        } else if actor.mode == "Fadeout" {
            actor.alpha -= 1.0 / 30.0
            if actor.alpha <= 0 {
                actor.alpha = 0
                actor.mode = "WaitForCam"
            }
        }
    }

    // MARK: Internal state helpers

    private func applyLevelsIfNeeded(hour: Int) {
        guard hour != appliedHour else { return }
        appliedHour = hour
        if isCustomNight {
            // Custom night: preserve player-selected levels from state.
            levels = [:]
            for id in Self.coreIDs {
                let v = (state.aiLevels.indices.contains(id) ? state.aiLevels[id] : 0)
                if v > 0 { levels[id] = v }
            }
        } else {
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour,
                                            difficulty: difficulty)
                .filter { Self.coreIDs.contains($0.key) }
            for (id, value) in levels where state.aiLevels.indices.contains(id) {
                state.aiLevels[id] = value
            }
        }

        for id in Self.coreIDs where (levels[id] ?? 0) > 0 && actors[id] == nil {
            let side = id == 2 ? 1 : id == 1 ? -1 : 0
            actors[id] = FBActor(
                id: id,
                stage: id == 3 ? "Wait" : "ShowStage",
                side: side,
                randomValue: Double.random(in: 0.75...1.25)
            )
        }
    }

    private func waitTime(for actor: FBActor) -> Double {
        let ai = Double(level(for: actor.id))
        return max(60, (50 - (ai * 2)) * actor.randomValue * 60 * (2.0 / 3.0))
    }

    private func reset(_ actor: FBActor, to stage: String) {
        actor.stage = stage
        actor.frame = 0
        actor.randomValue = Double.random(in: 0.75...1.25)
    }

    private static func doorIndex(_ side: Int) -> Int {
        side < 0 ? 0 : 1
    }

    /// The native slice has no occupancy bookkeeping yet, so a doorway is
    /// always available unless a door is physically shut.
    private static var doorwayAvailable: Bool { true }

    private static func camera(for actor: FBActor) -> Int? {
        switch actor.id {
        case 0:
            switch actor.stage {
            case "ShowStage": return FBCamera.showStage.rawValue
            case "DiningArea": return FBCamera.diningArea.rawValue
            case "Hallway", "Doorway", "Blocked":
                return actor.side < 0
                    ? FBCamera.leftHall.rawValue : FBCamera.rightHall.rawValue
            default: return nil
            }
        case 1:
            switch actor.stage {
            case "ShowStage", "TransitionA": return FBCamera.showStage.rawValue
            case "DiningArea", "TransitionB": return FBCamera.diningArea.rawValue
            default: return FBCamera.leftHall.rawValue
            }
        case 2:
            switch actor.stage {
            case "ShowStage", "TransitionA": return FBCamera.showStage.rawValue
            case "DiningArea", "TransitionB": return FBCamera.diningArea.rawValue
            default: return FBCamera.rightHall.rawValue
            }
        case 3:
            return actor.mode == "Wait" ? FBCamera.pirateCove.rawValue : nil
        default:
            return nil
        }
    }
}
