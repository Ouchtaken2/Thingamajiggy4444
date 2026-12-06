import Foundation

/// Nightmare finale and FNAF-4-style office variants from the 2.2.3 export:
/// - Nightmare (121, oShaderTest/oNightmareFredbear): temperature-overflow finale.
/// - Nightmare Freddy (122, oNightmareFreddy_*): Freddle latches on the window.
/// - Nightmare Bonnie (123, oNightmareBonnie_*): hallway descent with a flashlight
///   window before the kill timer.
/// - Nightmare Chica (124, oNightmareChica_*): window head-turn mask cue.
/// - Nightmare Foxy (125, oNightmareFoxy_*): countdown that ends in a jumpscare.
final class FBNightmareVariantManager {
    static let nightmareID = 121
    static let nightmareFreddyID = 122
    static let nightmareBonnieID = 123
    static let nightmareChicaID = 124
    static let nightmareFoxyID = 125

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var fredbearRoute = false

    final class NightmareState { var level = 0 }
    private(set) var nightmare = NightmareState()

    final class NightmareFreddyState {
        var active = false
        var timer = 0.0
    }
    private(set) var nightmareFreddy = NightmareFreddyState()

    final class NightmareBonnieState {
        var timer = 0.0
        var active = false
        var side = -1
    }
    private(set) var nightmareBonnie = NightmareBonnieState()

    final class NightmareChicaState {
        var timer = 0.0
        var headTurned = false
        var active = false
    }
    private(set) var nightmareChica = NightmareChicaState()

    final class NightmareFoxyState {
        var countdown = 0.0
        var active = false
    }
    private(set) var nightmareFoxy = NightmareFoxyState()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int, fredbearRoute: Bool) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        self.fredbearRoute = fredbearRoute
        appliedHour = -1
    }

    func update(dt: TimeInterval, hour: Int, timer: Double, maskDown: Bool, flashlight: Bool, flashX: Double) {
        applySchedule(upToHour: hour)
        // Nightmare finale content only runs on the Night 6 boss route (the
        // Nightmare finale) or the Custom/Endless roster approximation, where the
        // finale IDs get a default level.
        if fredbearRoute {
            updateNightmareFinale(dt: dt)
            updateNightmareFreddy(dt: dt, flashlight: flashlight, flashX: flashX)
            updateNightmareBonnie(dt: dt, ai: state.aiLevels[Self.nightmareBonnieID], flashlight: flashlight, flashX: flashX)
            updateNightmareChica(dt: dt, maskDown: maskDown)
            updateNightmareFoxy(dt: dt, ai: state.aiLevels[Self.nightmareFoxyID], maskDown: maskDown)
        }
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }

    // MARK: Nightmare (121) finale

    private func updateNightmareFinale(dt: TimeInterval) {
        let ai = state.aiLevels[Self.nightmareID]
        if ai <= 0 { return }
        if state.temperature >= 40 { onJumpscare?(Self.nightmareID) }
    }

    // MARK: Nightmare Freddy (122)

    private func updateNightmareFreddy(dt: TimeInterval, flashlight: Bool, flashX: Double) {
        let ai = state.aiLevels[Self.nightmareFreddyID]
        if ai <= 0 { nightmareFreddy.active = false; return }
        if !nightmareFreddy.active { nightmareFreddy.active = true; nightmareFreddy.timer = lerp(10, 5, Double(ai) / 20); return }
        nightmareFreddy.timer -= dt
        if flashlight, abs(flashX) > 400, abs(flashX) < 620 { nightmareFreddy.timer = lerp(10, 5, Double(ai) / 20); return }
        if nightmareFreddy.timer <= 0 { nightmareFreddy.active = false; onJumpscare?(Self.nightmareFreddyID) }
    }

    // MARK: Nightmare Bonnie (123)

    private func updateNightmareBonnie(dt: TimeInterval, ai: Int, flashlight: Bool, flashX: Double) {
        guard ai > 0 else {
            if nightmareBonnie.active { FBAudio.shared.stopSFX("sfxNightmareBonnieRun") }
            nightmareBonnie.active = false
            return
        }
        if !nightmareBonnie.active {
            // 2.2.3 oNightmareBonnie_Step_0: approach run sound.
            FBAudio.shared.playLoopedSFX("sfxNightmareBonnieRun")
        }
        nightmareBonnie.active = true
        nightmareBonnie.timer += dt
        if nightmareBonnie.timer >= lerp(7, 4, Double(ai) / 20) {
            nightmareBonnie.side = Bool.random() ? -1 : 1
            if flashlight, abs(flashX) > 400, abs(flashX) < 620, (flashX < 0) == (nightmareBonnie.side < 0) {
                nightmareBonnie.timer = 0
                // 2.2.3 oNightmareBonnie_Step_0: repelled.
                FBAudio.shared.stopSFX("sfxNightmareBonnieRun")
                FBAudio.shared.playSFX("sfxWindowScare")
                return
            }
            FBAudio.shared.stopSFX("sfxNightmareBonnieRun")
            nightmareBonnie.active = false
            onJumpscare?(Self.nightmareBonnieID)
        }
    }

    // MARK: Nightmare Chica (124)

    private func updateNightmareChica(dt: TimeInterval, maskDown: Bool) {
        let ai = state.aiLevels[Self.nightmareChicaID]
        guard ai > 0 else {
            if nightmareChica.active {
                nightmareChica.active = false
                nightmareChica.headTurned = false
                nightmareChica.timer = 0
            }
            return
        }
        let wasActive = nightmareChica.active
        nightmareChica.active = true
        if nightmareChica.timer == 0 {
            nightmareChica.headTurned = true
            // 2.2.3 oNightmareChica_Step_0: servo/creak on head turn (simplified).
            FBAudio.shared.playSFX("sfxServo")
            if !wasActive { FBAudio.shared.playSFX("sfxEndoCreak") }
        }
        let prev = nightmareChica.timer
        nightmareChica.timer += dt
        // 2.2.3 oNightmareChica_Step_0: periodic footstep (Frame % 60 == 45), simplified to ~1s.
        if Int(prev) != Int(nightmareChica.timer) {
            FBAudio.shared.playSFX("sfxMetalFootstep")
        }
        if nightmareChica.headTurned && !maskDown {
            nightmareChica.timer += dt
            if nightmareChica.timer > 1 { nightmareChica.active = false; onJumpscare?(Self.nightmareChicaID) }
        } else if !nightmareChica.headTurned {
            nightmareChica.timer = 0
        }
    }

    // MARK: Nightmare Foxy (125)

    private func updateNightmareFoxy(dt: TimeInterval, ai: Int, maskDown: Bool) {
        guard ai > 0 else {
            FBAudio.shared.stopSFX("sfxClockTickdown")
            nightmareFoxy.active = false
            return
        }
        nightmareFoxy.active = true
        nightmareFoxy.countdown -= dt
        // 2.2.3 oNightmareFoxy_Step_0: countdown warning in last 10s.
        if nightmareFoxy.countdown <= 10 {
            FBAudio.shared.playLoopedSFX("sfxClockTickdown")
        }
        if nightmareFoxy.countdown <= 0 {
            nightmareFoxy.countdown = lerp(35, 15, Double(ai) / 20)
            if maskDown {
                FBAudio.shared.stopSFX("sfxClockTickdown")
                return
            }
            nightmareFoxy.active = false
            FBAudio.shared.stopSFX("sfxClockTickdown")
            FBAudio.shared.playSFX("sfxWindowScare")
            onJumpscare?(Self.nightmareFoxyID)
        }
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    // MARK: Accessors for the office draw/tap layer

    func isActive(_ id: Int) -> Bool { false }

    func handleTap(at point: CGPoint) -> Bool { return false }

    func nightmareFreddyFlashActive() -> Bool { nightmareFreddy.active }
    func nightmareBonnieActive() -> Bool { nightmareBonnie.active }
    func nightmareBonnieSide() -> Int { nightmareBonnie.side }
    func nightmareChicaActive() -> Bool { nightmareChica.active }
    func nightmareChicaHeadTurned() -> Bool { nightmareChica.headTurned }
    func nightmareFoxyActive() -> Bool { nightmareFoxy.active }
}
