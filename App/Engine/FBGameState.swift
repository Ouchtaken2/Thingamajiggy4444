import Foundation

/// Mirrors the live `global.*` state that the story/night objects read and write.
/// The save payloads in FBSaveData are the persisted half of this; the fields
/// below are the runtime half (doors, cameras, power, tokens, etc.) taken from
/// SimpleScripts.gml, oDoor and oCamera in the 2.2.2 dump.
final class FBGameState {
    static let shared = FBGameState()

    // MARK: Progression (persisted)

    var night: FBNight = .number(1)
    var difficulty: Int = 1
    var guardID: Int = 0
    var route: Int = 0
    var canContinue: Bool = false
    var runTime: Double = 0
    var playtime: Double = 0
    var tokens: Int = 0

    // MARK: Office runtime (not persisted)

    /// GameMaker keeps power as a draining float. 100 is a full bar.
    var power: Double = 100
    /// global.Temperature, shared by the office and heat-based animatronics.
    var temperature: Double = 0
    /// global.Doors[0] is left, [1] is right (see oDoor.DoorNum).
    var doors = [false, false]
    var camUp = false
    var panelUp = false
    var fan = false
    var cam: Int = 0
    /// global.SavedCam, one-based like GML. Mangle skips both the live camera
    /// and the previously selected one when it picks its next hiding spot.
    var savedCam: Int = 1
    var tvCam = [0, 0]
    var turnedAround = false
    var flashlight = false
    var nightSpeedup: Double = 1
    var blockedInputs = [Bool](repeating: false, count: 40)

    // MARK: Boss route runtime (oCamera_Create_0 / oCamera_Step_0)

    /// `global.BossPhase`. Route 2/3 advance it through their level/HP phases.
    var bossPhase: Int = 0
    /// `oCamera.BossTimer`, shown on the boss score screen.
    var bossTimer: Double = 0
    /// `global.Progress` / `global.ProgressToMake` (360 at 1x speed).
    var progress: Double = 0
    var progressToMake: Double = 360
    /// `global.BaseBrightness` after the route override.
    var baseBrightness: Double = 0.5
    /// `DrainRate` from the selected route.
    var drainRate: Double = 1

    /// global.AILevels[0..<201], shared by the hallway and vent managers.
    var aiLevels = [Int](repeating: 0, count: 201)
    /// global.AudioLureX/Y plus the R.A.S.C. alternate lure.
    var audioLure = (x: 0, y: -1)
    var audioLureAlt = (x: 0, y: -1)
    /// global.Heater and global.MaskDown, consumed by oVentParent.
    var heater = false
    var maskDown = false
    /// Tool disable timers written by BB and JJ while they sit in the office.
    var flashlightDisabled: Double = 0
    var doorsDisabled: Double = 0
    /// GML `global.Tools.Doors[0/1]` per-door tool disable timers.
    var doorToolsDisabled = [Double](repeating: 0, count: 2)
    /// Owned upgrades used by vent lure chance and escape voice lines.
    var upgrades = Set<Int>()
    /// global.WindowOccupant and global.DoorOccupant (one window, two doors).
    var windowOccupant: Int = -1
    var doorOccupant = [-1, -1]
    /// oCamera.FlashlightPower and the projected horizontal aim offset.
    var flashlightPower: Double = 1
    var flashlightAimX: Double = 0

    /// Per-run minigame hi-scores (`global.HiScores`), used by Toy Freddy and
    /// minigame score checks. Index matches FBMinigameData / GML order.
    var hiScores: [Int] = FBGameState.defaultHiScores()

    private(set) var runSave = FBRunSave()
    private(set) var records = FBRecordsSave()

    static func defaultHiScores() -> [Int] {
        // initialize_minigame_scores() in MinigameData.gml
        var scores = [Int](repeating: 0, count: 30)
        if scores.count > 0 { scores[0] = 360 }
        if scores.count > 4 { scores[4] = 360 }
        if scores.count > 7 { scores[7] = 1200 }
        return scores
    }

    func setRunHiScore(id: Int, value: Int) {
        guard id >= 0 && id < hiScores.count else { return }
        hiScores[id] = value
    }

    func setOverallHiScore(id: Int, value: Int) {
        guard id >= 0 else { return }
        if records.hiScoresOverall.count <= id {
            records.hiScoresOverall.append(contentsOf: repeatElement(0, count: id - records.hiScoresOverall.count + 1))
        }
        records.hiScoresOverall[id] = value
    }

    func addTokensPerMinigame(id: Int, amount: Int) {
        guard id >= 0 else { return }
        if records.tokensPerMinigame.count <= id {
            records.tokensPerMinigame.append(contentsOf: repeatElement(0, count: id - records.tokensPerMinigame.count + 1))
        }
        records.tokensPerMinigame[id] += amount
    }

    private init() {}

    // MARK: Lifecycle

    /// Equivalent to the tail of SaveData.gml: initialize_save_data(),
    /// initialize_endless_data(), load_save(), load_permanent_data().
    func load() {
        runSave = FBSaveStore.loadRun() ?? FBRunSave()
        records = FBSaveStore.loadRecords() ?? FBRecordsSave()

        night = runSave.night
        difficulty = max(1, runSave.difficulty)
        guardID = runSave.guardID
        route = runSave.route
        canContinue = runSave.canContinue
        runTime = runSave.runTime
        playtime = records.playtime

        // default_settings() from SaveData.gml. These are the remap keys
        // input_check() indexes into global.Settings[0].
        if records.settings.isEmpty {
            records.settings = [
                [32, 27, 87, 65, 83, 68, 83, 87, 65, 68, 90, 88, 16,
                 49, 50, 51, 52, 53, 54, 55, 56, 81, 87, 69, 82, 32, 16],
                [0, 0],
                [10, 10, 10, 10, 0, 0, 0],
                [0, 0, 4, 1, 0, 0, 0]
            ]
        }
        if records.unlockedMinigames.isEmpty {
            records.unlockedMinigames = [true, true] + [Bool](repeating: false, count: 28)
        }
        if records.hiScoresOverall.isEmpty {
            records.hiScoresOverall = [Int](repeating: 0, count: 30)
            if records.hiScoresOverall.count > 0 { records.hiScoresOverall[0] = 360 }
            if records.hiScoresOverall.count > 4 { records.hiScoresOverall[4] = 360 }
            if records.hiScoresOverall.count > 7 { records.hiScoresOverall[7] = 360 }
        }

        power = 100
        temperature = 0
        doors = [false, false]
        camUp = false
        panelUp = false
        fan = false
        cam = 0
        savedCam = 1
        tvCam = [0, 0]
        turnedAround = false
        flashlight = false
        nightSpeedup = 1
        blockedInputs = [Bool](repeating: false, count: 40)
        bossPhase = 0
        bossTimer = 0
        progress = 0
        progressToMake = 360
        baseBrightness = 0.5
        drainRate = 1
        aiLevels = [Int](repeating: 0, count: 201)
        hiScores = Self.defaultHiScores()
        audioLure = (0, -1)
        audioLureAlt = (0, -1)
        heater = false
        maskDown = false
        flashlightDisabled = 0
        doorsDisabled = 0
        windowOccupant = -1
        doorOccupant = [-1, -1]
        flashlightPower = 1
        flashlightAimX = 0
    }

    /// Mirrors save_permanent_data()/create_save(). Only called when the run
    /// ends or the player quits deliberately, so we never clobber a PC save
    /// with half-initialised native state.
    func save() {
        runSave.night = night
        runSave.difficulty = difficulty
        runSave.guardID = guardID
        runSave.route = route
        runSave.canContinue = canContinue
        runSave.runTime = runTime
        records.playtime = playtime
        FBSaveStore.save(run: runSave)
        FBSaveStore.save(records: records)
    }

    // MARK: Input bindings

    /// raw key code for an input slot, matching input_check(arg0).
    func keyCode(for slot: Int) -> Int? {
        guard records.settings.indices.contains(0),
              records.settings[0].indices.contains(slot) else { return nil }
        return records.settings[0][slot]
    }

    func isBlocked(_ slot: Int) -> Bool {
        blockedInputs.indices.contains(slot) ? blockedInputs[slot] : false
    }

    /// block_matching_inputs() from ControlsScript.gml.
    func blockMatchingInputs(_ slot: Int) {
        guard let code = keyCode(for: slot) else { return }
        for i in blockedInputs.indices where i != slot {
            if keyCode(for: i) == code { blockedInputs[i] = true }
        }
    }

    // MARK: Office helpers (SimpleScripts.gml)

    var cameraAccessible: Bool { !turnedAround || camUp || panelUp }

    func hasUpgrade(_ id: Int) -> Bool {
        upgrades.contains(id)
    }

    func toggleDoor(_ side: Int) {
        let index = max(0, min(1, side))
        doors[index].toggle()
    }

    func closeDoor(_ side: Int) {
        let index = max(0, min(1, side))
        doors[index] = true
    }

    func openDoor(_ side: Int) {
        let index = max(0, min(1, side))
        doors[index] = false
    }

    func closeAllDoors() {
        doors = [false, false]
    }

    /// global.Power -= arg0. Clamped so a drained office doesn't wrap negative.
    func drainPower(_ amount: Double) {
        power = max(0, power - amount)
        if power <= 0 { power = -999 }
    }

    func addPower(_ amount: Double) {
        if power == -999 { power = 0 }
        power = max(0, power + amount)
    }
}
