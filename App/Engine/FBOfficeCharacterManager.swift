import Foundation

/// Simplified remaining office characters from the 2.2.3 export:
/// - Felix (119, `oShaderTest` data / Endless debt challenge): if active and
///   token balance is negative at 6 AM, trigger jumpscare. Full Endless/upgrade
///   debt system is not ported; this provides the core 6AM debt hook.
/// - Phone Guy (128, `oPhoneGuy_*`): nightly call indicator/mute state with
///   `sfxPhoneRing`, `sfxPhonePickup`, `sfxClick`, and `oPhoneGuy_Step_0` cadence.
///   Registered call-voice assets are not bundled; subtitles remain simplified.
final class FBOfficeCharacterManager {
    static let felixID = 119
    static let phoneGuyID = 128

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
        phoneActive = false
        callMuted = false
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
        // `oPhoneGuy_Step_0`. Frame-accurate ring/pickup cadence for the
        // concrete SFX; `TonightsCall` voice lines are not bundled. `dt` is kept
        // for `FBScene` compatibility; the original `Timer` advances per frame.
        if bossMode != .none {
            if phoneActive || (!callMuted && !answeredThisCall && rangThisCall) {
                FBAudio.shared.stopSFX("sfxPhoneRing")
            }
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
            // `if (Timer == 10)` `audio_play_sound(TonightsCall...)` is not
            // added: no registered call voice is bundled.
        }

        phoneFrame += 1
    }

    func muteCall() {
        guard phoneActive else { return }
        // 2.2.3 oPhoneGuy_Step_0: click + stop ring (+ stop call) on mute.
        FBAudio.shared.playSFX("sfxClick")
        FBAudio.shared.stopSFX("sfxPhoneRing")
        callMuted = true
        phoneActive = false
        answeredThisCall = true
    }

    var felixActive: Bool { state.aiLevels[Self.felixID] > 0 }
}



