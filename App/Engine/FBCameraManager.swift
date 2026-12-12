import Foundation

/// Ports the camera-puzzle group from the 2.2.2 export:
///
/// - `oMangle_Create_0` / `oMangle_Step_0` (ID 9): cycles between cameras on
///   monitor flips and builds Exposure while the player watches its current cam.
/// - `oPhantoms_Create_0` / `oPhantoms_Step_0` (ID 19): one shared object that
///   scatters several phantom sprites across cameras and builds Aggro while the
///   player watches an occupied camera with the flashlight off.
/// - `oMarionette_Create_0` / `oMarionette_Step_0` (ID 16): music-box timer that
///   shrinks with AI level and jumpscares when it hits zero.
/// - `oMusicMan_Create_0` / `oMusicMan_Step_0` (ID 31): plays short fake-out
///   cues and drops its head on a spring; it never kills directly.
/// - `oSpringtrap_Create_0` / `oSpringtrap_Step_0` (ID 20): a five-stage peek
///   route across cams 8 → 1 → 2 → 4 that retreats under the flashlight and
///   rushes the office through an open left door.
///
/// All canon timers run at the GML frame rate, so every `+= 1` below matches one
/// fixed 1/60 s update. Camera numbers are converted at the boundary: GML `Cam`
/// is one-based, `FBGameState.cam` is zero-based.
final class FBCameraManager {

    // MARK: ID constants (AnimatronicData.gml)

    static let mangleID = 9
    static let marionetteID = 16
    static let phantomsID = 19
    static let springtrapID = 20
    static let musicManID = 31

    /// `oMarionette` draws on GML CAM 6. Native camera indices are zero-based,
    /// so this is index 5 (`sCameraViews_5`).
    static let marionetteCamera = 5

    private static let order = [mangleID, marionetteID, phantomsID, springtrapID, musicManID]

    // MARK: Live actor state

    /// `oMangle`: CurrentCam is one-based; 0 means inactive.
    final class Mangle {
        var exposure: Double = 0
        var waitForFlip = false
        var camOrder: [Int] = []
        var camNum = 0
        var currentCam = 0

        init() { reshuffle() }

        /// `array_shuffle([1..8])` with the original "never start on cam 1" rule.
        func reshuffle() {
            var order = Array(1...8).shuffled()
            while order[0] == 1 { order.shuffle() }
            camOrder = order
            camNum = 0
            currentCam = order[0]
        }
    }

    /// `oPhantoms`: one shared instance representing up to six phantoms.
    final class Phantoms {
        var waitForFlip = false
        var currentCam = 0
        /// Index 0 is a sentinel; indices 1...8 map to one-based GML cameras.
        var currentCams: [Int] = [0] + [1, 2, 3, 4, 5, 6, 0, 0].shuffled()
        var amount = 0
        var aggro: Double = 0
        /// Phantom sprite index (0...5) used by the jumpscare renderer.
        var jumpscareIndex = 0
    }

    /// `oMarionette`: the music box on CAM 6 (kitchen).
    final class MusicBox {
        var maxMusic: Double = 60
        var timer: Double = 60
        var warning = false
    }

    /// `oMusicMan`: cue timer plus the spring-loaded head animation.
    final class MusicMan {
        struct Cue {
            let sound: String
            let length: Double
            let rate: Float
            let volume: Float
        }
        static let cues: [Cue] = [
            .init(sound: "sfxPhoneRing", length: 2, rate: 0.95, volume: 1),
            .init(sound: "sfxSteps", length: 2, rate: 1.2, volume: 1.5),
            .init(sound: "sfxGrowl", length: 2.5, rate: 0.9, volume: 1),
            .init(sound: "sfxEndoCreak", length: 1, rate: 0.95, volume: 0.5),
            .init(sound: "sfxFoxyRun", length: 1.2, rate: 0.9, volume: 1),
            .init(sound: "sfxFreddyLaugh2", length: 2, rate: 0.95, volume: 1),
            .init(sound: "sfxGoldenFreddyGiggle", length: 2, rate: 0.92, volume: 1),
            // `sfxFan`, `AudioLength=3`, `AudioPitch=.96`, `AudioGain=1`; per-instance stop preserves office fan.
            .init(sound: "sfxFan", length: 3, rate: 0.96, volume: 1),
            .init(sound: "sfxBlock", length: 0.5, rate: 0.85, volume: 1),
            .init(sound: "sfxKnocking", length: 1.25, rate: 1, volume: 1),
            .init(sound: "sfxDiscordPing", length: 0.5, rate: 1, volume: 1),
            .init(sound: "voc_ToyBonnie_OhSecurityGuy", length: 1.5, rate: 0.98, volume: 1),
            .init(sound: "voc_BB_Hi", length: 0.5, rate: 0.98, volume: 1),
            .init(sound: "voc_JJ_Hello", length: 1, rate: 0.98, volume: 1),
            .init(sound: "sfxMoltenFreddyClatter", length: 2, rate: 0.92, volume: 0.5),
            .init(sound: "sfxClatter", length: 2, rate: 0.9, volume: 0.5),
            .init(sound: "sfxWindowScare", length: 1, rate: 0.95, volume: 0.8),
        ]
        static let soundFakeout = ["sfxJumpscare_Funny_Pingas"] // `SOUND_Fakeout`, `SOUND_*`.
        // `SOUND_Laugh`, `Chuckle`, `choose_from_array`; `oMusicMan_Create_0` uses `[voc_MusicMan_Chuckle]`.
        static let soundLaugh = ["voc_MusicMan_Chuckle"]

        var frame: Double = 0
        var headOffset: Double = -128
        var headSpeed: Double = 0
        var headDown = false
        var playing = false
        var cueElapsed: Double = 0
        var cueLength: Double = 2
        var currentCueID: String?
        var currentCueInstanceID: UUID?
        var chuckleInstanceID: UUID?
    }

    /// `oSpringtrap`: stage 0...4, with `killing` replacing the GML "Kill"
    /// string state.
    final class Springtrap {
        var stage = 0
        var frame: Double = 0
        var randomValue = Double.random(in: 0.75...1.25)
        /// Matches `oSpringtrap_Create_0`, which starts at cam 4 even though
        /// stage 0 is drawn on cam 8 (see `stageCamera`).
        var currentCam = 4
        var killing = false

        /// Camera used by the Draw / radar events for the current stage.
        var stageCamera: Int {
            switch stage {
            case 0: return 8
            case 1: return 1
            case 2: return 2
            default: return 4
            }
        }
    }

    // MARK: Public state for rendering

    private(set) var mangle: Mangle?
    private(set) var phantoms: Phantoms?
    private(set) var musicBox: MusicBox?
    private(set) var musicMan: MusicMan?
    private(set) var springtrap: Springtrap?

    var onJumpscare: ((Int) -> Void)?
    /// `oPhantoms_Step_0` forces `global.CamUp = 0` when Aggro hits 1.
    var onMonitorForceDown: (() -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]
    private var musicManMuted = false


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
        mangle = nil
        phantoms = nil
        musicBox = nil
        musicMan = nil
        springtrap = nil
        if musicManMuted { FBAudio.shared.setMusicManAudioMuted(false); musicManMuted = false }
        FBAudio.shared.setAudioVolumes() // `oMusicMan_CleanUp_0`, `set_audio_volumes`.
        FBAudio.shared.stopSFX("sfxMangleGarble")
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        mangle != nil || phantoms != nil || musicBox != nil
            || musicMan != nil || springtrap != nil
    }

    // MARK: Frame update

    func update(
        dt: TimeInterval,
        hour: Int,
        camUp: Bool,
        cam: Int,
        flashlight: Bool,
        doors: [Bool]
    ) {
        applyLevelsIfNeeded(hour: hour)

        // One-based GML camera for this frame.
        let gmlCam = cam + 1
        let savedCam = state.savedCam

        if mangle != nil { updateMangle(camUp: camUp, gmlCam: gmlCam, savedCam: savedCam) }
        if phantoms != nil {
            updatePhantoms(camUp: camUp, gmlCam: gmlCam, flashlight: flashlight)
        }
        if musicBox != nil { updateMusicBox() }
        if musicMan != nil { updateMusicMan() }
        if springtrap != nil {
            updateSpringtrap(camUp: camUp, gmlCam: gmlCam,
                             flashlight: flashlight, doors: doors)
        }
    }

    /// `oCamButtonSpecial_Step_0`: the "Reset Music" button on CAM 6.
    func resetMusicBox() {
        guard let box = musicBox else { return }
        box.timer = box.maxMusic
    }

    // MARK: oMangle

    private func updateMangle(camUp: Bool, gmlCam: Int, savedCam: Int) {
        guard let m = mangle else { return }
        let ai = Double(level(for: Self.mangleID))
        guard ai > 0 else {
            m.currentCam = 0
            FBAudio.shared.stopSFX("sfxMangleGarble")
            return
        }
        if camUp {
            m.waitForFlip = true
        } else if m.waitForFlip {
            repeat {
                m.camNum = (m.camNum + 1) % m.camOrder.count
            } while m.camOrder[m.camNum] == gmlCam || m.camOrder[m.camNum] == savedCam
            m.currentCam = m.camOrder[m.camNum]
            m.waitForFlip = false
        }

        let watched = camUp && gmlCam == m.currentCam
        if watched {
            // 2.2.3 oMangle_Step_0: loop garble while watched.
            FBAudio.shared.playLoopedSFX("sfxMangleGarble")
            m.exposure += 1
        } else {
            FBAudio.shared.stopSFX("sfxMangleGarble")
            // lerp(300, 600, AI / 20)
            let drainRate = 300 + (300 * (ai / 20))
            m.exposure = max(m.exposure - (1 / drainRate), 0)
        }

        if m.exposure > 180 + ((60 - 180) * (ai / 20)) {
            FBAudio.shared.stopSFX("sfxMangleGarble")
            onJumpscare?(Self.mangleID)
        }
    }

    // MARK: oPhantoms

    private func updatePhantoms(camUp: Bool, gmlCam: Int, flashlight: Bool) {
        guard let p = phantoms else { return }
        let ai = Double(level(for: Self.phantomsID))
        p.amount = ai == 0 ? 0 : Int(floor(((ai * 6) / 24) + 1))

        if camUp {
            p.waitForFlip = true
        } else if p.waitForFlip {
            p.currentCams = [0] + [1, 2, 3, 4, 5, 6, 0, 0].shuffled()
            p.waitForFlip = false
            p.aggro = 0
        }

        if gmlCam != p.currentCam {
            p.currentCam = gmlCam
            p.aggro = 0
        }

        let occupied = p.currentCams.indices.contains(gmlCam)
            ? p.currentCams[gmlCam] : 0
        if occupied != 0 && occupied <= p.amount && camUp {
            // oCamera.CamAlpha is always 0 in the native slice (no camera fade),
            // so the aggro branch is always taken while the cam is up.
            p.aggro += (0.333 + ((0.75 - 0.333) * (ai / 20))) / 60
            if flashlight {
                p.aggro = max(p.aggro - ((1.5 * state.flashlightPower) / 60), -1)
            }
        }

        if p.aggro >= 1 {
            p.jumpscareIndex = max(0, min(5, occupied - 1))
            FBAudio.shared.playSFX("sfxMonitor")
            onMonitorForceDown?()
            onJumpscare?(Self.phantomsID)
        }
    }

    // MARK: oMarionette

    private func updateMusicBox() {
        guard let box = musicBox else { return }
        let ai = Double(level(for: Self.marionetteID))
        box.maxMusic = 60 - (ai * 1.5)
        box.timer = min(box.timer, box.maxMusic)

        if ai > 0 {
            box.timer -= 1.0 / 60.0
        }

        let multiplier = box.maxMusic - box.timer
        if box.timer <= 10 && box.timer > 0 {
            let phase = Int(floor(multiplier / (0.333 + (box.timer / 15))))
            box.warning = phase % 2 == 0
        } else {
            box.warning = false
        }

        if box.timer <= 0 {
            onJumpscare?(Self.marionetteID)
            // GML parks it at 999; the next clamps against MusicMax.
            box.timer = 999
        }
    }

    // MARK: oMusicMan

    private func updateMusicMan() {
        guard let mm = musicMan else { return }
        let ai = Double(level(for: Self.musicManID))
        // `oMusicMan` `AI==21`: `audio_group_set_gain(...,0,0); exit`.
        if ai == 21 {
            if !musicManMuted {
                FBAudio.shared.setMusicManAudioMuted(true)
                musicManMuted = true
            }
            return
        }
        if musicManMuted {
            FBAudio.shared.setMusicManAudioMuted(false)
            musicManMuted = false
        }

        if !mm.playing && mm.frame >= (30 - ai) {
            // 2.2.3 oMusicMan_Step_0: pick random cue sound, play it, reset frame.
            let cue = MusicMan.cues.randomElement() ?? .init(sound: "sfxGrowl", length: 2.5, rate: 0.9, volume: 1)
            mm.currentCueID = cue.sound
            mm.cueLength = cue.length
            mm.cueElapsed = 0
            mm.playing = true
            mm.frame = Double.random(in: -1...1)
            mm.currentCueInstanceID = FBAudio.shared.playSFX(cue.sound, rate: cue.rate, volume: cue.volume)
        }

        if mm.playing {
            mm.cueElapsed += 1.0 / 60.0
            let trackPosition = mm.currentCueInstanceID.map { FBAudio.shared.soundTrackPosition($0) } ?? mm.cueElapsed
            // `audio_sound_get_track_position(PlayingSound) > AudioLength`.
            if trackPosition > mm.cueLength {
                if let instanceID = mm.currentCueInstanceID {
                    FBAudio.shared.stopSFXInstance(instanceID)
                } else if let cueID = mm.currentCueID {
                    FBAudio.shared.stopSFX(cueID)
                }
                mm.playing = false
                mm.currentCueID = nil
                mm.currentCueInstanceID = nil
                // GML: play sfxRecordScratch, then a chuckle; head drops until chuckle ends.
                FBAudio.shared.playSFX("sfxRecordScratch")
                // `Chuckle`, `SOUND_Laugh`, `choose_from_array`, `audio_play_sound`, `audio_is_playing`.
                mm.chuckleInstanceID = FBAudio.shared.playSFX(MusicMan.soundLaugh.randomElement() ?? "sfxNOTHING")
                mm.headDown = true
                mm.headSpeed = 10

            }
        }

        if mm.headDown {
            let chucklePlaying = mm.chuckleInstanceID.map { FBAudio.shared.isSFXPlayingInstance($0) } ?? false
            if !chucklePlaying {
                mm.headDown = false
                mm.headSpeed = 15
                mm.chuckleInstanceID = nil
            }
        }

        // `Target = (binary_to_sign(HeadDown) * 128) + 24`
        let target = (mm.headDown ? 1.0 : -1.0) * 128 + 24
        mm.headSpeed += ((target - mm.headOffset) * 0.2 - mm.headSpeed) * 0.2
        mm.headOffset += mm.headSpeed

        if ai > 0 {
            mm.frame += 1.0 / 60.0
        } else {
            mm.frame = 0
        }
    }

    // MARK: oSpringtrap

    private func updateSpringtrap(
        camUp: Bool,
        gmlCam: Int,
        flashlight: Bool,
        doors: [Bool]
    ) {
        guard let s = springtrap else { return }
        let ai = Double(level(for: Self.springtrapID))
        if ai == 0 {
            s.stage = 0
            s.frame = 0
            s.killing = false
        }

        let waitTime = ((42 + ((12 - 42) * (ai / 20))) * s.randomValue * 60) + 300

        if s.killing {
            // oSpringtrap_Step_0 case "Kill": check first, then advance.
            if s.frame > 60 { onJumpscare?(Self.springtrapID) }
            s.frame += 1
            return
        }

        switch s.stage {
        case 0...3:
            // lerp(10, 8, AI / 20) * oCamera.FlashlightPower
            let vanishRate = (10 + ((8 - 10) * (ai / 20))) * state.flashlightPower
            if !(gmlCam == s.currentCam && camUp) {
                s.frame += 1
            } else if flashlight {
                s.frame = min(s.frame - vanishRate, 600)
            }

            if s.frame > waitTime {
                s.frame = 300
                s.stage += 1
                moveSpringtrap(s)
            }
            if s.frame < 0 {
                if s.stage == 0 {
                    s.frame = 0
                } else {
                    s.frame = 300
                    s.stage -= 1
                    moveSpringtrap(s)
                }
            }
        case 4:
            if s.frame > waitTime {
                s.frame = 0
                s.killing = true
            }
            if !doors[0] {
                s.frame += waitTime / 300
            }
        default:
            break
        }
    }

    /// `play_move_sound()`: the switch runs on the *new* stage, so this also
    /// reselects the camera the next stage reacts on.
    private func moveSpringtrap(_ s: Springtrap) {
        switch s.stage {
        case 0: s.currentCam = 8
        case 1: s.currentCam = 1
        case 2: s.currentCam = 2
        default: s.currentCam = 4
        }
        // 2.2.3 oSpringtrap_Create_0 play_move_sound(): Move1 for stages 0/1/2/4, Move2 close for stage 3.
        // Positional audio/fuzz_up omitted (simplified).
        let sound = (s.stage == 3) ? "sfxSpringtrapMove2" : "sfxSpringtrapMove1"
        FBAudio.shared.playSFX(sound)
        s.randomValue = Double.random(in: 0.75...1.25)
    }

    // MARK: Hourly ai_set (oCamera_Step_1)

    private func applyLevelsIfNeeded(hour: Int) {
        guard hour != appliedHour else { return }
        appliedHour = hour

        if isCustomNight {
            levels = [:]
            for id in Self.order {
                let v = (state.aiLevels.indices.contains(id) ? state.aiLevels[id] : 0)
                if v > 0 { levels[id] = v }
            }
        } else {
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour,
                                            difficulty: difficulty)
                .filter { Self.order.contains($0.key) }
            for (id, value) in levels where state.aiLevels.indices.contains(id) {
                state.aiLevels[id] = value
            }
        }

        if (levels[Self.mangleID] ?? 0) > 0 && mangle == nil {
            mangle = Mangle()
        }
        if (levels[Self.phantomsID] ?? 0) > 0 && phantoms == nil {
            phantoms = Phantoms()
        }
        if (levels[Self.marionetteID] ?? 0) > 0 && musicBox == nil {
            let box = MusicBox()
            box.timer = box.maxMusic
            musicBox = box
        }
        if (levels[Self.musicManID] ?? 0) > 0 && musicMan == nil {
            musicMan = MusicMan()
        }
        if (levels[Self.springtrapID] ?? 0) > 0 && springtrap == nil {
            springtrap = Springtrap()
        }
    }
}
