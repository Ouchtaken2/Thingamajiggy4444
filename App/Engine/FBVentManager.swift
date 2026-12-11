import Foundation

/// Per-character tuning from the Create events of oToyBonnie, oWitheredChica,
/// oBB, oJJ, oMrHippo, oLefty, oPigpatch and oNeddBear. All eight inherit the
/// same oVentParent state machine, so one Swift runner handles the whole group.
struct FBVentConfig {
    let id: Int
    let name: String
    let lureChance: Double
    let moveSpeed: Double
    let heaterSpeed: Double
    let fooledByMask: Bool
    let eyeIndex: Int
    let lethalInOffice: Bool
}

/// Live counterpart of an oVentParent instance.
final class FBVentActor {
    let id: Int
    var ventX: Int
    var ventY: Int
    var frame: Double = 0
    var xTarget: Int = 0
    var mode = "Vents"
    var maskTime: Double = 0
    var heaterHP: Double = 1
    var randomValue: Double
    var faceSide: Int = 0
    var eyeDegree: Double = 0
    var hippoTimer: Double = 0
    var funny = 0
    var hippoSoundInstanceID: UUID?
    var saidGlassesLine = false

    init(id: Int, ventX: Int, ventY: Int, randomValue: Double) {
        self.id = id
        self.ventX = ventX
        self.ventY = ventY
        self.randomValue = randomValue
    }
}

/// Ports oVentParent_Create_0 / oVentParent_Step_0, the shared vent-grid AI
/// used by eight 2.2.2 animatronics. Audio lure, heater, mask and the BB/JJ
/// tool-disable effects are included; voice lines are not.
final class FBVentManager {

    var onJumpscare: ((Int, Int) -> Void)?

    private let state = FBGameState.shared
    private(set) var actors: [Int: FBVentActor] = [:]

    private var nightNumber = 1
    private var isCustomNight = false
    private var appliedHour = -1

    static let mrHippoID = 32
    static let soundBlockedDeathcoin = "voc_MrHippo_FakeDeathcoin"

    private static let order = [7, 12, 14, 15, 32, 33, 60, 61]

    private static let configs: [Int: FBVentConfig] = [
        7: FBVentConfig(id: 7, name: "Toy Bonnie", lureChance: 0.75,
                        moveSpeed: 1.15, heaterSpeed: 1, fooledByMask: true,
                        eyeIndex: 0, lethalInOffice: true),
        12: FBVentConfig(id: 12, name: "Withered Chica", lureChance: 0.25,
                         moveSpeed: 0.8, heaterSpeed: 0.75, fooledByMask: true,
                         eyeIndex: 1, lethalInOffice: true),
        14: FBVentConfig(id: 14, name: "BB", lureChance: 0,
                         moveSpeed: 0.5, heaterSpeed: 1, fooledByMask: true,
                         eyeIndex: 2, lethalInOffice: false),
        15: FBVentConfig(id: 15, name: "JJ", lureChance: 1,
                         moveSpeed: 0.5, heaterSpeed: 0, fooledByMask: true,
                         eyeIndex: 3, lethalInOffice: false),
        32: FBVentConfig(id: 32, name: "Mr. Hippo", lureChance: 0.5,
                         moveSpeed: 1, heaterSpeed: 1, fooledByMask: true,
                         eyeIndex: 4, lethalInOffice: false),
        33: FBVentConfig(id: 33, name: "Lefty", lureChance: 1,
                         moveSpeed: 1, heaterSpeed: 1, fooledByMask: false,
                         eyeIndex: 5, lethalInOffice: true),
        60: FBVentConfig(id: 60, name: "Pigpatch", lureChance: 0,
                         moveSpeed: 0.5, heaterSpeed: 3, fooledByMask: false,
                         eyeIndex: 6, lethalInOffice: true),
        61: FBVentConfig(id: 61, name: "Nedd Bear", lureChance: 1,
                         moveSpeed: 1.2, heaterSpeed: 1.25, fooledByMask: false,
                         eyeIndex: 7, lethalInOffice: true)
    ]

    // 2.2.3 oVentParent/oToyBonnie/oBB/oJJ/oLefty/oWitheredChica Create/Step voice IDs.
    // Simplified: non-positional playSFX (no reverb_sound bus/position), no dynamic
    // get_misc_voicelines lists (Pigpatch/NeddBear/MrHippo monologue) since names vary.
    private static let entryVoices: [Int: [String]] = [
        7:  ["voc_ToyBonnie_OhSecurityGuy", "voc_ToyBonnie_ISeeYou", "voc_ToyBonnie_ISpy"],
        12: ["voc_WitheredChica_InHereSomewhere", "voc_WitheredChica_NeedAHug", "voc_WitheredChica_SqueezePastHere"],
        14: ["voc_BB_Hello2", "voc_BB_Hello3", "voc_BB_Hi"],
        15: ["voc_JJ_Hello", "voc_JJ_HelloThere2"],
        33: ["voc_Lefty_Shhhhhhhhhh"]
    ]
    private static let leaveVoices: [Int: [String]] = [
        7:  ["voc_ToyBonnie_JustFreddy", "voc_ToyBonnie_FindYouEventually", "voc_ToyBonnie_TimeForThis"],
        12: ["voc_WitheredChica_MySensors", "voc_WitheredChica_SeeingThings", "voc_WitheredChica_TheWind"],
        14: ["voc_BB_BuhBye", "voc_BB_Laugh1", "voc_BB_Laugh2"],
        15: ["voc_JJ_ByeBye1", "voc_JJ_ByeBye2"],
        33: ["sfxVentSqueak2"]
    ]
    private static let coolGlassesVoices: [Int: [String]] = [
        7:  ["voc_ToyBonnie_Shades1", "voc_ToyBonnie_Shades2"],
        12: ["voc_WitheredChica_Shades"],
        14: ["voc_BB_Shades"],
        15: ["voc_JJ_Shades1", "voc_JJ_Shades2"]
    ]
    private static let officeEnterVoices: [Int: String] = [
        14: "voc_BB_Laugh3",
        15: "voc_JJ_Oopsies"
    ]
    private static let officeLeaveVoices: [Int: String] = [
        14: "voc_BB_Laugh2",
        15: "voc_JJ_ByeBye1"
    ]

    /// Explicit `ai_set` values now live in FBNightSchedule. The generic
    /// numbered-night ramp below is still merged in, matching the previous
    /// native approximation that treats every vent ID as salvaged.

    // MARK: Lifecycle

    func configure(night: FBNight) {
        switch night {
        case .number(let value):
            nightNumber = max(1, value)
            isCustomNight = false
        case .mode(let m):
            nightNumber = 5
            isCustomNight = (m == "Custom")
        }
        appliedHour = -1
        actors = [:]
        state.flashlightDisabled = 0
        state.doorsDisabled = 0

        for id in Self.order {
            let x = Int.random(in: -2...2)
            let y = Int.random(in: -1...0)
            let actor = FBVentActor(
                id: id,
                ventX: id == 33 ? Int.random(in: -1...1) : x,
                ventY: id == 33 ? -1 : y,
                randomValue: Double.random(in: 0.85...1.15)
            )
            decideTarget(actor)
            actors[id] = actor
        }
    }

    func level(for id: Int) -> Int {
        guard state.aiLevels.indices.contains(id) else { return 0 }
        return state.aiLevels[id]
    }

    func config(for id: Int) -> FBVentConfig? {
        Self.configs[id]
    }

    // MARK: Simulation

    /// One call per fixed 1/60 s step. `hour` is the native whole-hour clock.
    func update(hour: Int) {
        applyLevelsIfNeeded(hour: hour)

        for id in Self.order {
            guard let actor = actors[id], let config = Self.configs[id] else { continue }
            step(actor, config: config)
        }
    }

    private func step(_ actor: FBVentActor, config: FBVentConfig) {
        let ai = level(for: actor.id)
        if ai == 0 { actor.frame = 0 }
        if ai == 21 {
            actor.mode = "InOffice"
            actor.frame = 90
        }

        let moveFactor = ai <= 0 ? 1 : Double(ai) / 20
        let waitTime = (15 + (5 - 15) * moveFactor) * 60
            * (actor.randomValue / config.moveSpeed)

        switch actor.mode {
        case "Vents":
            stepVents(actor, config: config, ai: ai, waitTime: waitTime)
        case "Office":
            stepOffice(actor, config: config, ai: ai, waitTime: waitTime)
        case "InOffice":
            stepInOffice(actor, config: config)
        default:
            actor.mode = "Vents"
        }

        actor.frame += 1
    }

    private func stepVents(_ actor: FBVentActor, config: FBVentConfig,
                           ai: Int, waitTime: Double) {
        let lure = state.audioLure
        let alt = state.audioLureAlt

        if actor.id == 33 && ((actor.ventX, actor.ventY) == lure
            || (actor.ventX, actor.ventY) == alt) {
            // Lefty actively avoids lures instead of being drawn to them.
            actor.frame = 0
        }

        if state.heater {
            actor.frame -= 1
            let drain = (config.heaterSpeed / 60)
                * (1.5 + (0.75 - 1.5) * (ai <= 0 ? 0 : Double(ai) / 20))
            actor.heaterHP -= drain
            if actor.heaterHP <= 0 && actor.ventY > -1 {
                actor.heaterHP = 1
                actor.ventY -= 1
                // 2.2.3 oVentParent_Step_0: heater pushback crunch.
                FBAudio.shared.playSFX("sfxBitCrunch")
            }
        } else {
            actor.heaterHP = 1
        }

        actor.maskTime = 0
        guard actor.frame > waitTime else {
            actor.eyeDegree += (0 - actor.eyeDegree) / 15
            return
        }

        if !actor.frame.isFinite { actor.frame = waitTime }

        if actor.id == 33 {
            let direction = leftyDirection(actor, lure: lure, alt: alt)
            actor.ventX += direction.0
            actor.ventY += direction.1
        } else {
            if abs(actor.xTarget) == 1 { checkOccupiedVents(actor) }
            let primaryDistance = abs(actor.ventX - lure.x) + abs(actor.ventY - lure.y)
            let altDistance = abs(actor.ventX - alt.x) + abs(actor.ventY - alt.y)
            let lureChance = config.lureChance
                + (state.upgrades.contains(61) ? 0.2 : 0)
                + (state.upgrades.contains(62) ? 0.5 : 0)

            if primaryDistance <= 1 && Double.random(in: 0...1) <= lureChance {
                actor.ventX = lure.x
                actor.ventY = lure.y
                decideTarget(actor)
            } else if altDistance <= 1 && Double.random(in: 0...1) <= lureChance {
                actor.ventX = alt.x
                actor.ventY = alt.y
                decideTarget(actor)
            } else if actor.ventX == actor.xTarget {
                actor.ventY += 1
                decideTarget(actor)
            } else {
                actor.ventX += Self.sign(actor.xTarget - actor.ventX)
            }
        }

        if actor.ventY >= 2 {
            actor.mode = "Office"
            actor.faceSide = actor.ventX
        }
        // 2.2.3 oVentParent_Step_0: VentSound(0.1) on vent movement (including move into office).
        FBAudio.shared.playSFX("sfxVentRumble")
        actor.frame = 0
        actor.randomValue = Double.random(in: 0.85...1)
        actor.eyeDegree += (0 - actor.eyeDegree) / 15
    }

    private func stepOffice(_ actor: FBVentActor, config: FBVentConfig,
                            ai: Int, waitTime: Double) {
        if actor.frame == 1 {
            actor.maskTime = 100
            // 2.2.3 oVentParent_Step_0: VentSound(1) on office entry.
            FBAudio.shared.playSFX("sfxVentRumble")
            // 2.2.3 oVentParent_Step_0: entry voice (simplified, non-positional).
            playEntryVoice(for: actor)
        }

        if actor.frame > 360 + (waitTime / 5) {
            switch actor.id {
            case 14:
                let killChance = nightNumber * nightNumber
                if Int.random(in: 0..<100) < killChance || state.difficulty == 3 {
                    fireJumpscare(actor)
                } else {
                    actor.frame = 0
                    actor.mode = "InOffice"
                    if let s = Self.officeEnterVoices[actor.id] { FBAudio.shared.playSFX(s) }
                }
            case 15:
                actor.frame = 0
                actor.mode = "InOffice"
                if let s = Self.officeEnterVoices[actor.id] { FBAudio.shared.playSFX(s) }
            case 32:
                actor.frame = 0
                actor.mode = "InOffice"
                actor.hippoTimer = 600
            default:
                fireJumpscare(actor)
            }
        }

        if state.maskDown && actor.frame > 60 && config.fooledByMask {
            actor.maskTime -= 1
            actor.frame -= 1
        } else {
            actor.maskTime += 0.25
        }

        if actor.maskTime <= 0 {
            actor.frame = 0
            actor.mode = "Vents"
            // 2.2.3 oVentParent_Step_0: leave voice / cool-glasses line (simplified).
            playLeaveVoice(for: actor)
            actor.ventX = Int.random(in: -2...2)
            actor.ventY = -1
            decideTarget(actor)
            // 2.2.3 oVentParent_Step_0: VentSound(1) on vent leave.
            FBAudio.shared.playSFX("sfxVentRumble")
            // block_tokens() from SimpleScripts.gml.
            state.tokens += 1
        }
        actor.eyeDegree += (1 - actor.eyeDegree) / 15
    }

    private func stepInOffice(_ actor: FBVentActor, config: FBVentConfig) {
        switch actor.id {
        case 14:
            state.flashlightDisabled += 1.0 / 60.0
        case 15:
            state.doorsDisabled += 1.0 / 60.0
        case 32:
            actor.hippoTimer -= 1
            if actor.hippoTimer <= 0 { returnToVents(actor) }

            if let hippoSoundInstanceID = actor.hippoSoundInstanceID {
                if !FBAudio.shared.isSFXReverbPlayingInstance(hippoSoundInstanceID) { returnToVents(actor) }
            } else {
                returnToVents(actor)
            }

            if actor.funny == 1 {
                actor.funny = 2
                if let hippoSoundInstanceID = actor.hippoSoundInstanceID {
                    FBAudio.shared.setSFXReverbInstanceGain(hippoSoundInstanceID, gain: 0, durationMilliseconds: 0)
                    FBAudio.shared.pauseSFXReverbInstance(hippoSoundInstanceID)
                }
                // `reverb_sound(SOUND_BlockedDeathcoin,0,0,false,1.75,1,0.1);`.
                _ = FBAudio.shared.playSFXReverb(
                    Self.soundBlockedDeathcoin,
                    reverbSize: 1.0,
                    reverbMix: 0.1,
                    reverbGain: 1.75
                )
            } else if actor.funny == 2, !FBAudio.shared.isSFXReverbPlaying(Self.soundBlockedDeathcoin) {
                actor.funny = 0
                if let hippoSoundInstanceID = actor.hippoSoundInstanceID {
                    FBAudio.shared.resumeSFXReverbInstance(hippoSoundInstanceID)
                    FBAudio.shared.setSFXReverbInstanceGain(hippoSoundInstanceID, gain: 1, durationMilliseconds: 1000)
                }
            }
        default:
            break
        }

        if (actor.id == 14 || actor.id == 15) && actor.frame >= 1800 {
            returnToVents(actor)
        }
        actor.eyeDegree += (0 - actor.eyeDegree) / 15
    }


    /// `oShopItem_DeathCoin` `CurrentChar==32`, Mr. Hippo `InOffice`, `Funny=1`; `CanKill=false`.
    @discardableResult
    func triggerMrHippoFakeDeathcoin() -> Bool {
        guard let actor = actors[Self.mrHippoID], actor.mode == "InOffice" else { return false }
        actor.funny = 1
        return true
    }

    // MARK: Grid helpers (oVentParent_Create_0)

    private func decideTarget(_ actor: FBVentActor) {
        actor.xTarget = max(-2, min(2, actor.ventX + Int.random(in: -2...2)))
        if actor.ventY == 1 {
            actor.xTarget = Self.sign(actor.ventX)
            if actor.xTarget == 0 {
                actor.xTarget = Bool.random() ? 1 : -1
            }
        }
    }

    private func checkOccupiedVents(_ actor: FBVentActor) {
        var available = [true, true]
        for other in actors.values where other.ventY >= 2 {
            let index = Self.sign(other.ventX) < 0 ? 0 : 1
            available[index] = false
        }
        let targetIndex = Self.sign(actor.xTarget) < 0 ? 0 : 1
        if !available[targetIndex] && actor.ventY == 1 {
            actor.xTarget *= -1
        }
    }

    /// Lefty picks the move that maximises distance from the primary lure and
    /// never steps onto either lure cell; the 2.2.2 parent does this explicitly.
    private func leftyDirection(_ actor: FBVentActor,
                                lure: (x: Int, y: Int),
                                alt: (x: Int, y: Int)) -> (Int, Int) {
        let onLure = (actor.ventX, actor.ventY) == lure
            || (actor.ventX, actor.ventY) == alt
        func allowed(_ x: Int, _ y: Int) -> Bool {
            guard (-2...2).contains(x), (-1...1).contains(y) else { return false }
            if (x, y) == lure || (x, y) == alt { return false }
            if y == 1 && abs(x) != 1 && actor.ventY == 0 { return false }
            return true
        }

        if onLure {
            var options: [(Int, Int)] = []
            for option in [(-1, 0), (1, 0), (0, -1), (0, 1)]
                where allowed(actor.ventX + option.0, actor.ventY + option.1) {
                options.append(option)
            }
            return options.randomElement() ?? (0, 0)
        }

        var best = (0, 0)
        var bestDistance = -1.0
        let priority = actor.ventX == 0 ? 0 : -Self.sign(actor.ventX)
        let candidates: [(Int, Int)] = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        for candidate in candidates {
            let x = actor.ventX + candidate.0
            let y = actor.ventY + candidate.1
            guard allowed(x, y) else { continue }
            var distance = Double(abs(x - lure.x) + abs(y - lure.y))
            if candidate.1 > 0 && abs(actor.ventX) != 2 { distance += 1 }
            if distance > bestDistance
                || (distance == bestDistance && candidate.0 == priority) {
                best = candidate
                bestDistance = distance
            }
        }
        return best
    }

    private func returnToVents(_ actor: FBVentActor) {
        actor.hippoSoundInstanceID = nil
        // 2.2.3 oVentParent_Step_0: BB/JJ office-leave voice.
        if actor.id == 14 || actor.id == 15, let s = Self.officeLeaveVoices[actor.id] {
            FBAudio.shared.playSFX(s)
        }
        actor.frame = 0
        actor.mode = "Vents"
        actor.ventX = Int.random(in: -2...2)
        actor.ventY = -1
        decideTarget(actor)
    }

    private func playEntryVoice(for actor: FBVentActor) {
        // 2.2.3 oVentParent_Step_0: WitheredChica rare BigButt easter-egg line (simplified: random chance, no unlock flag persistence).
        if actor.id == 12, Int.random(in: 0...1000) == 1 {
            FBAudio.shared.playSFX("voc_WitheredChica_BigButt")
            return
        }
        guard let options = Self.entryVoices[actor.id], let pick = options.randomElement() else {
            FBAudio.shared.playSFX("sfxVentSqueak") // 2.2.3 default SOUND_Enter
            return
        }
        FBAudio.shared.playSFX(pick)
    }

    private func playLeaveVoice(for actor: FBVentActor) {
        // 2.2.3 oVentParent_Step_0: cool-glasses line (upgrade 37), else normal leave.
        if !actor.saidGlassesLine,
           let cool = Self.coolGlassesVoices[actor.id], !cool.isEmpty,
           state.upgrades.contains(37), Int.random(in: 0...3) == 1 {
            actor.saidGlassesLine = true
            if let pick = cool.randomElement() { FBAudio.shared.playSFX(pick) }
            return
        }
        guard let options = Self.leaveVoices[actor.id], let pick = options.randomElement() else {
            FBAudio.shared.playSFX("sfxVentSqueak2") // 2.2.3 default SOUND_Leave
            return
        }
        FBAudio.shared.playSFX(pick)
    }

    private func fireJumpscare(_ actor: FBVentActor) {
        onJumpscare?(actor.id, Self.sign(actor.ventX))
    }

    // MARK: AI level ramp (oCamera_Step_1)

    private func applyLevelsIfNeeded(hour: Int) {
        guard hour != appliedHour else { return }
        appliedHour = hour
        if isCustomNight {
            // Custom night: preserve player-selected levels.
            return
        }

        let lvl = 2 + sqrt(Double(nightNumber)) * 4
        let minLvl = max(1, lvl / 2)
        let maxLvl = lvl + 3
        let factor = 1 + (Double(state.difficulty) - 1) * 0.5
        let specificLevels = FBNightSchedule.levels(night: nightNumber,
                                                    throughHour: hour,
                                                    difficulty: state.difficulty)

        var next = [Int: Int]()
        for h in 0...max(0, hour) {
            let base: Double
            switch h {
            case 0, 1: base = minLvl
            case 2, 3: base = lvl
            case 4: base = (maxLvl + lvl) / 2
            default: base = maxLvl
            }
            for id in Self.order {
                let generic = Int(round(base * factor))
                let specific = specificLevels[id] ?? 0
                next[id] = max(next[id] ?? 0, generic, specific)
            }
        }

        for id in Self.order {
            if state.aiLevels.indices.contains(id) {
                state.aiLevels[id] = min(20, next[id] ?? 0)
            }
        }
    }

    private static func sign(_ value: Int) -> Int {
        value < 0 ? -1 : value > 0 ? 1 : 0
    }
}
