import Foundation

/// Simplified remaining office characters from the 2.2.3 export:
/// - Felix (119, `oShaderTest` data / Endless debt challenge): if active and
///   token balance is negative at 6 AM, trigger jumpscare. Full Endless/upgrade
///   debt system is not ported; this provides the core 6AM debt hook.
/// - Phone Guy (128, `oPhoneGuy_*`): simplified nightly call indicator/mute state.
///   Audio/subtitles are not wired in the native port; the office shows a mute
///   control while a call is active.
final class FBOfficeCharacterManager {
    static let felixID = 119
    static let phoneGuyID = 128

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    // Phone Guy (simplified oPhoneGuy_Step_0/Draw_77)
    private(set) var phoneActive = false
    private(set) var callMuted = false
    private var phoneTimer: Double = 0

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        phoneActive = false
        callMuted = false
        phoneTimer = 0
    }

    func update(dt: TimeInterval, hour: Int, bossMode: FBBossMode) {
        applySchedule(upToHour: hour)
        updatePhoneGuy(dt: dt, bossMode: bossMode)
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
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
        // oPhoneGuy_Step_0: no call during boss modes; otherwise ring briefly then
        // play call until muted/finished. Audio is not wired, so we model the
        // visible mute state only.
        if bossMode != .none {
            phoneActive = false
            return
        }
        if callMuted { phoneActive = false; return }
        phoneTimer += dt
        // Activate a short call window at the start of the night.
        if phoneTimer >= 1.0 && phoneTimer < 45.0 {
            phoneActive = true
        } else if phoneTimer >= 45.0 {
            phoneActive = false
            callMuted = true
        }
    }

    func muteCall() {
        guard phoneActive else { return }
        callMuted = true
        phoneActive = false
    }

    var felixActive: Bool { state.aiLevels[Self.felixID] > 0 }
}
