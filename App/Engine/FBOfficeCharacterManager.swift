import Foundation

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

    // `oPhoneGuy_Create_0`. `PhoneCalls`, `TonightsCall`.
    private static let phoneCalls = [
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
    private var phoneFrame = 0
    private var rangThisCall = false
    private var answeredThisCall = false
    private var tonightsCallID: String?
    private var tonightsCallPlayingInstanceID: UUID?
    // `oPhoneGuy_Create_0`. `NightMusicGain=-1`; `voc_PhoneCall_FrickRoll` saved level.
    private var nightMusicGain: Float = -1

    func configure(night: FBNight, difficulty: Int) {
        // `oPhoneGuy_Create_0`. `TonightsCall`, `PhoneCalls`, `global.CallMuted`.
        callMuted = false
        tonightsCallID = nil
        tonightsCallPlayingInstanceID = nil
        nightMusicGain = -1

        switch night {
        case .number(let value):
            nightNumber = max(1, value)
            isCustomNight = false
            if !callMuted {
                let calls = Self.phoneCalls
                let index = max(1, value) - 1
                if index < calls.count { tonightsCallID = calls[index] }
            }
        case .mode(let m):
            nightNumber = 5
            isCustomNight = (m == "Custom")
            // `TonightsCall=undefined`; separate `oPhoneGuy_Nightmare` / Endless
            // call variants are not part of this batch.
            tonightsCallID = nil
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        phoneActive = false
        phoneFrame = 0
        rangThisCall = false
        answeredThisCall = false
    }

    func update(dt: TimeInterval, hour: Int, bossMode: FBBossMode) {
        applySchedule(upToHour: hour)
        updatePhoneGuy(dt: dt, bossMode: bossMode)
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
            if phoneFrame > 10, let callID = tonightsCallID, !FBAudio.shared.isSFXPlaying(callID) {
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

        phoneFrame += 1
    }

    func muteCall() {
        guard phoneActive else { return }
        // 2.2.3 oPhoneGuy_Step_0: click + stop ring (+ stop call) on mute.
        FBAudio.shared.playSFX("sfxClick")
        FBAudio.shared.stopSFX("sfxPhoneRing")
        if let callID = tonightsCallID { FBAudio.shared.stopSFX(callID) } // `audio_stop_sound(TonightsCall);`
        tonightsCallPlayingInstanceID = nil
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



