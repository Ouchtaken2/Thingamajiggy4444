import Foundation

/// `oPhoneGuy_Nightmare`. Audio event matching; rendering is simplified.
final class FBPhoneGuyNightmare {
    let voiceClip = "voc_Michael_Call1" // `VoiceClip=voc_Michael_Call1`.
    private(set) var currentSoundID: String? // `CurrentSound`, `sfxNOTHING`.
    private(set) var soundPlayingInstanceID: UUID? // `SoundPlaying`.
    var callTimer: Double { max(0.0, 3.0 - (Double(callFrame) / 60.0)) } // `CallTimer`.
    private var callFrame = 0 // Frame-accurate `CallTimer` matching; original starts at `CallTimer=3`.

    // `set_soundclip`. `subtitle`. Original `voc_Michael_Call1`.
    private(set) var subtitleList: [String] = [] // `SubtitleList`.
    private(set) var subtitleTimingList: [Double] = [] // `SubtitleTimingList`.
    private(set) var subtitleEntry = 0 // `SubtitleEntry`.
    private(set) var subtitleSpeaker = "" // `get_call_speaker`.
    var subtitleEndpoint: Double { // `SubtitleEndpoint`.
        if subtitleTimingList.count > subtitleEntry + 1 { return subtitleTimingList[subtitleEntry + 1] }
        return 999
    }
    var subtitleText: String { // `SubtitleText`.
        guard subtitleList.indices.contains(subtitleEntry) else { return "" }
        return subtitleSpeaker + ": " + subtitleList[subtitleEntry]
    }

    private static let michaelCall1SubtitleList = [
        "Well, here we are.",
        "Seems they cut power to a lot of the systems around the building...",
        "Figures, seeing as we're...not exactly meant to be here.",
        "But that shouldn't be a problem.",
        "We have all we need.",
        "Boot that game up when you're ready.",
        "I'm counting on you.",
    ]
    private static let michaelCall1SubtitleTiming = [0.0, 2.7, 7.1, 12.4, 14.6, 17.5, 19.9]

    /// `oPhoneGuy_Nightmare_Create_0`. `CallTimer=3`; `if BossPhase > 0 CallTimer=0`.
    func start(bossPhase: Int = 0) {
        callFrame = bossPhase > 0 ? 179 : 0 // `CallTimer`. `BossPhase`. `set_soundclip`.
        currentSoundID = nil
        soundPlayingInstanceID = nil
        subtitleList = [] // `SubtitleList`.
        subtitleTimingList = [] // `SubtitleTimingList`.
        subtitleEntry = 0 // `SubtitleEntry`.
        subtitleSpeaker = "" // `get_call_speaker`.
    }

    func update(dt: TimeInterval) {
        // `oPhoneGuy_Nightmare_Draw_77`. `CallTimer`, `CurrentSound`, `SoundPlaying`.
        if currentSoundID != nil {
            let callPlaying = soundPlayingInstanceID.map { FBAudio.shared.isSFXPlayingInstance($0) } ?? false

            // `oPhoneGuy_Nightmare_Draw_77`. `Subtitle*`, `audio_sound_get_track_position`, `audio_is_playing`.
            let trackPosition = soundPlayingInstanceID.map { FBAudio.shared.soundTrackPosition($0) } ?? 0
            if trackPosition > subtitleEndpoint { subtitleEntry += 1 }

            if !callPlaying {
                currentSoundID = nil // `CurrentSound=sfxNOTHING`.
                FBAudio.shared.playSFX("sfxPhonePickup") // `audio_play_sound(sfxPhonePickup,10,false);`
            }
        }

        // `if (CallTimer==2)`, `if (CallTimer==1)`, `if (CallTimer>0)`, `if (CallTimer==0)`.
        if callFrame == 60 { FBAudio.shared.playSFX("sfxPhoneRing") } // `CallTimer==2`.
        if callFrame == 120 {
            // `CallTimer==1`. `audio_stop_sound(sfxPhoneRing); audio_play_sound(sfxPhonePickup,...);`
            FBAudio.shared.stopSFX("sfxPhoneRing")
            FBAudio.shared.playSFX("sfxPhonePickup")
        }
        if callFrame < 180 {
            callFrame += 1 // Original `CallTimer -= dt`; `FBGameLoop` is fixed 1/60.
            if callFrame == 180 {
                setSoundClip(voiceClip) // `if CallTimer==0 set_soundclip(VoiceClip);`
            }
        }
        _ = dt
    }

    private func setSoundClip(_ id: String) {
        // `set_soundclip`. `CurrentSound`, `SoundPlaying`, `audio_play_sound`.
        currentSoundID = id
        soundPlayingInstanceID = FBAudio.shared.playSFX(id)
        subtitleEntry = 0 // `SubtitleEntry=0`.
        if id == voiceClip {
            subtitleList = Self.michaelCall1SubtitleList // `subtitle(voc_Michael_Call1)[0]`.
            subtitleTimingList = Self.michaelCall1SubtitleTiming // `subtitle(voc_Michael_Call1)[1]`.
            subtitleSpeaker = "MICHAEL" // `oPhoneGuy_Nightmare`. `MICHAEL: `.
        } else {
            subtitleList = []
            subtitleTimingList = []
            subtitleSpeaker = ""
        }
    }

    func skip() {
        // `oPhoneGuy_Nightmare`. Skip button + `muteCall`.
        FBAudio.shared.stopSFX("sfxPhoneRing") // `audio_stop_sound(sfxPhoneRing);`
        FBAudio.shared.stopSFX(voiceClip) // `audio_stop_sound(VoiceClip);`
        callFrame = 0 // `CallTimer=0`.
        currentSoundID = nil // `CurrentSound=sfxNOTHING`.
        soundPlayingInstanceID = nil
        subtitleList = [] // `SubtitleList`.
        subtitleTimingList = [] // `SubtitleTimingList`.
        subtitleEntry = 0 // `SubtitleEntry`.
        subtitleSpeaker = "" // `get_call_speaker`.
        FBAudio.shared.playSFX("sfxPhonePickup") // `audio_play_sound(sfxPhonePickup,10,false);`
    }
}

/// Simplified remaining office characters from the 2.2.3 export:
/// - Felix (119, `oShaderTest` data / Endless debt challenge): if active and
///   token balance is negative at 6 AM, trigger jumpscare. Full Endless/upgrade
///   debt system is not ported; this provides the core 6AM debt hook.
/// - Phone Guy (128, `oPhoneGuy_*`): nightly call indicator/mute state with
///   `sfxPhoneRing`, `sfxPhonePickup`, `sfxClick`, `oPhoneGuy_Step_0` cadence,
///   and `vocPhoneGuy1…vocPhoneGuy6`. Subtitles remain simplified.
final class FBOfficeCharacterManager {
    static let felixID = 119
    static let phoneGuyID = 128

    // `oPhoneGuy`. Original `subtitle(vocPhoneGuy1)`.
    private static let phoneGuy1SubtitleList = [
        "...Hello? Hello hello?",
        "Hey, I hope this message finds you well!",
        "Now I've got a salvaging job in the morning, and I imagine you got a looong night ahead of you,",
        "Sooo, for the both of our sakes, I'll try to make this brief.",
        "First and foremost: Your job!",
        "I'm sure your manager already went over this, but...wouldn't hurt to cover it again.",
        "So you, as the night watchman here, have two duties:",
        "Keeping intruders out, and keeping all our equipment in here safe...",
        "Most notable of which being, of course, being our animatronic band!",
        "Y'see the animatronic characters here...you may notice they tend to move around at night.",
        "DON'T FRET - It's completely normal! Even animatronics need their exercise.",
        "Stops their mechanisms from locking up when they need to perform in the morning, and saves our maintenance crew a looot of hassle.",
        "Now, that normally wouldn't be an issue for you, but our animatronics...",
        "Well...they also have a tendency to wander to parts of the building they aren't supposed to be in...",
        "...Which might also include your office.",
        "Because of that, you'll wanna keep an eye on them with your cameras,",
        "just make sure they aren't straying too far away from their intended areas.",
        "Oh, and if one reaches the doorway to your office,",
        "it might be a good idea to close either of those handy mechanical doors.",
        "There should be one on both sides of your office.",
        "They stop almost any animatronic.",
        "Just close 'em, wait for the 'THUNK!'...",
        "...And the animatronic should go right back to their stage.",
        "Only close them if you absolutely NEED to, though,",
        "the doors drain power and power isn't something you've got a lot of.",
        "And I say ALMOST every animatronic because there IS one that's a little special, though it isn't hard to deal with.",
        "Just click that 'Reset Music' button on the entrance camera every once in a while and it should leave you be.",
        "Now if you're wondering why a place like this needs heavy duty mechanical doors,",
        "or what all these others tools you have at your disposal are,",
        "my answer to both of these questions is:",
        "Don't worry about it! You probably won't need to use 'em tonight anyway.",
        "We just wanna make sure our guards are safe and have the means to defend themselves against any threat that comes their way!",
        "...Like, y'know. Burglars. Vandals. Those kinds of threats.",
        "Other than that, the only thing you really have to worry about is your temperature!",
        "The AC's shot, so you'll have to rely on your fan.",
        "Just turn it on every so often, it should cool you right back down.",
        "Just don't leave it on for TOO long, it drains power too.",
        "Oh yeah, and while all you SHOULD really need tonight are the cameras and doors,",
        "feel free to flip through the different systems on your monitor and try out some of the other tools just to get a feel for them too.",
        "It doesn't hurt to be prepared!",
        "Now I think that's everything...unless I'm forgetting about something...",
        "No no! I'm sure that's-",
        "What the!?",
        "*CRASH!*",
    ]
    private static let phoneGuy1SubtitleTiming = [
        0,
        2,
        4.5,
        9.3,
        12.9,
        14.9,
        19.1,
        22.4,
        26.3,
        30.2,
        34.9,
        38.8,
        45.1,
        49.4,
        53.8,
        56.1,
        59.2,
        63.1,
        65.5,
        69.1,
        71.5,
        73.9,
        75.9,
        78.6,
        80.6,
        84.4,
        90.8,
        96.1,
        99.4,
        101.9,
        103.7,
        107.4,
        113.7,
        119.1,
        122.3,
        125.1,
        128.3,
        131.6,
        135.8,
        141.8,
        143.9,
        150.9,
        153.6,
        153.8,
    ]

    // `oPhoneGuy_Create_0`. `PhoneCalls`, `TonightsCall`.
    private static let defaultPhoneCalls = [
        "vocPhoneGuy1", "vocPhoneGuy2", "vocPhoneGuy3",
        "vocPhoneGuy4", "vocPhoneGuy5", "vocPhoneGuy6",
    ]

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    // Phone Guy (simplified oPhoneGuy_Step_0/Draw_77)
    private(set) var phoneActive = false
    private(set) var callMuted = false
    private(set) var muteDisabled = false
    private var phoneFrame = 0
    private var rangThisCall = false
    private var answeredThisCall = false
    private var tonightsCallID: String?
    private var tonightsCallPlayingInstanceID: UUID?
    private var phoneCalls = FBOfficeCharacterManager.defaultPhoneCalls

    // `oPhoneGuy_Draw_77`. `SubtitleList`, `SubtitleTimingList`, `SubtitleEntry`, `SubtitleEndpoint`.
    private(set) var subtitleList: [String] = []
    private(set) var subtitleTimingList: [Double] = []
    private(set) var subtitleEntry = 0
    private(set) var subtitleSpeaker = "" // `get_call_speaker`.
    var subtitleEndpoint: Double { // `SubtitleEndpoint`.
        if subtitleTimingList.count > subtitleEntry + 1 { return subtitleTimingList[subtitleEntry + 1] }
        return 999
    }
    var subtitleText: String { // `SubtitleText`.
        guard subtitleList.indices.contains(subtitleEntry) else { return "" }
        return subtitleSpeaker + ": " + subtitleList[subtitleEntry]
    }

    // `oPhoneGuy_Create_0`. `ShuffleMode`, `ShuffleCalls`, `ShuffleCallsHeard`.
    var shuffleMode = false
    var shuffleCalls: [String] = []
    var shuffleCallsHeard: [Int] = []

    // `oPhoneGuy_Create_0`. `EndlessInventory.BossCall`, `EndlessRound`, `UnlockedAnimatronics`.
    var endlessBossCall = false
    var endlessRound = 0
    var unlockedAnimatronic127 = false
    // `oPhoneGuy_Create_0`. `NightMusicGain=-1`; `voc_PhoneCall_FrickRoll` saved level.
    private var nightMusicGain: Float = -1
    private var nightmarePhoneGuy: FBPhoneGuyNightmare?

    func configure(night: FBNight, difficulty: Int) {
        // `oPhoneGuy_Create_0`. `TonightsCall`, `PhoneCalls`, `global.CallMuted`.
        callMuted = false
        muteDisabled = false
        tonightsCallID = nil
        tonightsCallPlayingInstanceID = nil
        nightMusicGain = -1
        subtitleList = [] // `SubtitleList`.
        subtitleTimingList = [] // `SubtitleTimingList`.
        subtitleEntry = 0 // `SubtitleEntry`.
        subtitleSpeaker = "" // `get_call_speaker`.

        // `ShuffleMode`. `PhoneCalls=global.ShuffleData.PhoneCalls`; caller can
        // provide `shuffleCalls`; otherwise use `PhoneCalls`.
        if shuffleMode && !shuffleCalls.isEmpty { phoneCalls = shuffleCalls } else { phoneCalls = Self.defaultPhoneCalls }

        switch night {
        case .number(let value):
            nightNumber = max(1, value)
            isCustomNight = false
            if !callMuted {
                let calls = phoneCalls
                let index = max(1, value) - 1
                if index < calls.count { tonightsCallID = calls[index] }
                // `!array_contains(global.ShuffleCallsHeard,get_call_id(voc_PhoneCallTutorial))`
                if !shuffleCallsHeard.contains(getCallID("voc_PhoneCallTutorial"))
                    && tonightsCallID == "voc_PhoneCallTutorial" {
                    muteDisabled = true
                }
            }
        case .mode(let m):
            nightNumber = 5
            isCustomNight = (m == "Custom")
            if m == "Endless" && endlessBossCall && endlessRound != 10 {
                // `oPhoneGuy_Create_0`. `TonightsCall=voc_PhonyCall`.
                tonightsCallID = "voc_PhonyCall"
                if !unlockedAnimatronic127 { muteDisabled = true } // `UnlockedAnimatronics[127]`.
                endlessBossCall = false // `global.EndlessInventory.BossCall=false`.
            } else {
                tonightsCallID = nil
            }
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        phoneActive = false
        phoneFrame = 0
        rangThisCall = false
        answeredThisCall = false
    }

    /// `get_call_id`. Returns index in original `voiceline_database(128).ShuffleCalls`, or `-1`.
    func getCallID(_ id: String) -> Int {
        shuffleCalls.firstIndex(of: id) ?? -1
    }

    /// `get_call_speaker`. `SubtitleText`. Original `SimpleScripts`.
    static func getCallSpeaker(_ id: String) -> String {
        switch id {
        case "vocPhoneGuy1":
            return "PHONE GUY"
        case "vocPhoneGuy2":
            return "PHONE GEEK"
        case "vocPhoneGuy3":
            return "PHONE GAL"
        case "vocPhoneGuy4", "vocPhoneGuy5":
            return "PHONE GOON"
        case "vocPhoneGuy6":
            return "THE BOSS"
        case "voc_PhonyCall":
            return "THE BOSS?"
        default:
            return "???"
        }
    }

    func update(dt: TimeInterval, hour: Int, bossMode: FBBossMode) {
        applySchedule(upToHour: hour)
        updatePhoneGuy(dt: dt, bossMode: bossMode)

        // `oPhoneGuy_Step_0`. `if oCamera.BossMode==1 ... instance_create(oPhoneGuy_Nightmare); instance_destroy();`
        if bossMode == .happiestDay {
            if nightmarePhoneGuy == nil {
                let nightmare = FBPhoneGuyNightmare()
                nightmare.start(bossPhase: state.bossPhase) // `BossPhase`. `CallTimer`.
                nightmarePhoneGuy = nightmare
            }
            nightmarePhoneGuy?.update(dt: dt)
        } else {
            nightmarePhoneGuy = nil
        }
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

    // MARK: Felix (119)

    /// GML Endless/upgrade debt hook (simplified): Felix jumpscares at 6 AM if
    /// he is active and the player ends the night in token debt.
    func felixJumpscareAt6AM() -> Bool {
        let ai = state.aiLevels[Self.felixID]
        guard ai > 0 else { return false }
        if state.tokens < 0 {
            onJumpscare?(Self.felixID)
            return true
        }
        return false
    }

    // MARK: Phone Guy (128)

    private func updatePhoneGuy(dt: TimeInterval, bossMode: FBBossMode) {
        // `oPhoneGuy_Step_0`. Frame-accurate ring/pickup/call cadence for the
        // concrete SFX; `dt` is kept for `FBScene` compatibility; original `Timer`
        // advances per frame. Subtitles are simplified.
        if bossMode != .none {
            if phoneActive || (!callMuted && !answeredThisCall && rangThisCall) {
                FBAudio.shared.stopSFX("sfxPhoneRing")
            }
            if let callID = tonightsCallID { FBAudio.shared.stopSFX(callID) }
            tonightsCallPlayingInstanceID = nil
            phoneActive = false
            return
        }
        if callMuted { phoneActive = false; return }

        if phoneFrame == 1 {
            phoneActive = true
        }

        if phoneActive {
            // `if ((Timer % 3) == 1 && Timer < 10)`.
            if phoneFrame % 3 == 1 && phoneFrame < 10 {
                // `audio_play_sound(sfxPhoneRing,50,false)`.
                FBAudio.shared.playSFX("sfxPhoneRing")
                rangThisCall = true
            }
            // `if (Timer == 8)`.
            if phoneFrame == 8 {
                // `audio_stop_sound(sfxPhoneRing); audio_play_sound(sfxPhonePickup,...);`
                FBAudio.shared.stopSFX("sfxPhoneRing")
                FBAudio.shared.playSFX("sfxPhonePickup")
                answeredThisCall = true
            }
            // `if (Timer == 10)` `audio_play_sound(TonightsCall,50,false);`
            if phoneFrame == 10, let callID = tonightsCallID {
                // `TonightsCall`, `TonightsCallPlaying`, `audio_play_sound`.
                tonightsCallPlayingInstanceID = FBAudio.shared.playSFX(callID)

                // `if (!array_contains(global.ShuffleCallsHeard,get_call_id(TonightsCall))) array_push(...);`
                let callNumber = getCallID(callID)
                if !shuffleCallsHeard.contains(callNumber) { shuffleCallsHeard.append(callNumber) }

                // `oPhoneGuy_Create_0` / `oPhoneGuy_Draw_77`. `Subtitles`, `SubtitleEntry=0`.
                subtitleEntry = 0
                subtitleSpeaker = Self.getCallSpeaker(callID) // `get_call_speaker`.
                if callID == "vocPhoneGuy1" {
                    subtitleList = Self.phoneGuy1SubtitleList // `subtitle(vocPhoneGuy1)[0]`.
                    subtitleTimingList = Self.phoneGuy1SubtitleTiming // `subtitle(vocPhoneGuy1)[1]`.
                } else {
                    subtitleList = [] // `subtitle(TonightsCall)`; registered calls with data remain simplified.
                    subtitleTimingList = []
                }

                // `oPhoneGuy_Step_0`. `voc_PhoneCall_WithLyrics`:
                // `audio_sound_set_track_position(TonightsCallPlaying,audio_sound_get_track_position(global.Music)-10);`
                if callID == "voc_PhoneCall_WithLyrics", let instanceID = tonightsCallPlayingInstanceID {
                    FBAudio.shared.setSoundTrackPosition(instanceID, seconds: FBAudio.shared.musicTrackPosition() - 10)
                }

                // `voc_PhoneCall_FrickRoll`. `NightMusicGain`; `audio_sound_gain(global.Music,0,2000);`
                if callID == "voc_PhoneCall_FrickRoll" {
                    nightMusicGain = FBAudio.shared.currentMusicGain() // `audio_sound_get_gain(global.Music);`
                    FBAudio.shared.setAudioGroupGain(.music, gain: 0, durationMilliseconds: 2000)
                }
            }

            // `oPhoneGuy_Draw_77`. `PhoneActive==2`, `Timer>10`, `TonightsCall!=undefined`.
            if phoneFrame > 10, let callID = tonightsCallID {
                let callPlaying = FBAudio.shared.isSFXPlaying(callID) // `audio_is_playing`.
                let trackPosition = tonightsCallPlayingInstanceID.map { FBAudio.shared.soundTrackPosition($0) } ?? 0
                // `Subtitle*`. `audio_sound_get_track_position`, `SubtitleEndpoint`, `SubtitleEntry`.
                if trackPosition > subtitleEndpoint { subtitleEntry += 1 }

                if !callPlaying {
                    // `audio_play_sound(sfxPhonePickup,10,false);`, `PhoneActive=0`.
                    FBAudio.shared.playSFX("sfxPhonePickup")
                    phoneActive = false
                    answeredThisCall = true
                    // `if (!instance_exists(oJumpscare)) global.CallMuted=true;`
                    callMuted = true
                    tonightsCallPlayingInstanceID = nil
                    if nightMusicGain != -1 {
                        // `audio_sound_gain(global.Music,NightMusicGain,1000);`
                        FBAudio.shared.setAudioGroupGain(.music, gain: nightMusicGain, durationMilliseconds: 1000)
                    }
                }
            }
        }

        phoneFrame += 1
    }

    func muteCall() {
        if muteDisabled {
            FBAudio.shared.playSFX("sfxError") // `MuteDisabled`. `error()` -> `audio_play_sound(sfxError,10,false);`
            return
        }

        // `oPhoneGuy_Nightmare`. Skip `sfxPhoneRing`, `VoiceClip`, `sfxPhonePickup`, `CallTimer`, `CurrentSound`.
        if nightmarePhoneGuy != nil {
            nightmarePhoneGuy?.skip()
            return
        }
        guard phoneActive else { return }
        // 2.2.3 oPhoneGuy_Step_0: click + stop ring (+ stop call) on mute.
        FBAudio.shared.playSFX("sfxClick")
        FBAudio.shared.stopSFX("sfxPhoneRing")
        if let callID = tonightsCallID { FBAudio.shared.stopSFX(callID) } // `audio_stop_sound(TonightsCall);`
        tonightsCallPlayingInstanceID = nil
        subtitleList = [] // `SubtitleList`.
        subtitleTimingList = [] // `SubtitleTimingList`.
        subtitleEntry = 0 // `SubtitleEntry`.
        subtitleSpeaker = "" // `get_call_speaker`.
        if nightMusicGain != -1 {
            // `audio_sound_gain(global.Music,NightMusicGain,1000);`
            FBAudio.shared.setAudioGroupGain(.music, gain: nightMusicGain, durationMilliseconds: 1000)
        }
        callMuted = true
        phoneActive = false
        answeredThisCall = true
    }

    var felixActive: Bool { state.aiLevels[Self.felixID] > 0 }
}



