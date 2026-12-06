import Foundation

/// Simplified Fredbear boss attack sequence from the 2.2.3 export
/// (`oFredbear_Step_0.gml`, `oFredbearAttack_Claw_Step_0.gml`,
/// `oFredbearAttack_BackWindow_Step_0.gml`).
///
/// Boss route 4 (`BossMode 3`, the Night 6 Fredbear boss) drops the office
/// loop into the boss survival sequence: the boss winds up, then picks an
/// attack. Simplified native behaviour:
/// - idle: attack cooldown loop (`TimeToNextAttack`, first attack ~9 s).
/// - windup: short wind-up before the chosen attack fires.
/// - attacking: doorway claw (book a free doorway, kill timer, player closes
///   the door to block) or back-window (book the office window, kill timer,
///   flashlight flash repels before the timer drains).
/// - kill: jumpscare through the office `jumpscareSet`.
final class FBBossFredbearManager {
    static let attackID = 126 // oFredbearAttack_Parent - the boss's attack actor.
    static let bossID = 127    // oFredbear - the boss itself (Phony Boss).

    var onJumpscare: ((Int, Int) -> Void)?

    private let state = FBGameState.shared

    enum Phase { case idle, windup, attacking, cooldown }

    private var phase = Phase.idle
    private var timeToNextAttack = 9.0
    private var attacksUsed = 0
    private var windUp = 0.0
    private var attackKind = 0 // 0 = back-window, 1 = doorway claw
    private var difficulty = 1

    // Claw attack state (oFredbearAttack_Claw_Step_0.gml):
    // TimeUntilKill = lerp(10, 7, Difficulty). 0 = inactive, -1 left, 1 right.
    private var attackingSide = 0
    private var timeUntilKill = 0.0

    // Back-window attack state (oFredbearAttack_BackWindow_Step_0.gml):
    // TimeToKill = lerp(24, 14, AI / 20); flashes needed = round(lerp(4, 8, AI / 20)).
    private var windowActive = false
    private var killTimer = 0.0
    private var timeToKill = 24.0
    private var flashesLeft = 4
    private var flashSoundCooldown = 0.0
    private var windowStaticPlaying = false
    private var clawSoundPlaying = false

    func configure(night: FBNight, difficulty: Int, bossMode: FBBossMode) { _ = night; _ = bossMode
        self.difficulty = max(1, difficulty)
        phase = .idle
        timeToNextAttack = 9.0
        attacksUsed = 0
        windUp = 0.0
        attackKind = 0
        attackingSide = 0
        timeUntilKill = 0.0
        windowActive = false
        killTimer = 0.0
        timeToKill = 24.0
        flashesLeft = 4
        flashSoundCooldown = 0.0
        stopAttackSounds()
    }

    func update(dt: TimeInterval, boss: FBBossRoute, timer: Double, maskDown: Bool, flashlight: Bool, flashX: Double, doors: [Bool]) { _ = timer; _ = maskDown
        guard boss.mode == .fredbear else { return }
        let currentPhase = phase
        switch currentPhase {
        case .idle:
            timeToNextAttack -= dt
            if timeToNextAttack > 0 { return }
            // Simplified attack choice (oFredbear_Step_0.gml): back-window
            // while the office window is free, otherwise a doorway claw.
            attackKind = state.windowOccupant < 0 ? 0 : 1
            windUp = 1.0
            phase = .windup
        case .windup:
            windUp -= dt
            if windUp > 0 { return }
            if beginAttack(doors: doors) { phase = .attacking }
            else { phase = .cooldown }
        case .attacking:
            if windowActive {
                updateWindow(dt: dt, flashlight: flashlight, flashX: flashX)
            } else if attackingSide != 0 {
                updateClaw(dt: dt, doors: doors)
            } else {
                phase = .cooldown
            }
        case .cooldown:
            clearAttackState()
            phase = .idle
            timeToNextAttack = 9.0
            attacksUsed += 1
            if attacksUsed >= 3 { timeToNextAttack = 30.0 }
        }
    }

    private func scaled(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    private func clearAttackState() {
        if windowActive, state.windowOccupant == Self.bossID { state.windowOccupant = -1 }
        if attackingSide != 0 {
            let idx = attackingSide < 0 ? 0 : 1
            if state.doorOccupant.indices.contains(idx),
               state.doorOccupant[idx] == Self.attackID {
                state.doorOccupant[idx] = -1
            }
        }
        windowActive = false
        attackingSide = 0
        killTimer = 0
        timeUntilKill = 0
        stopAttackSounds()
    }

    private func stopAttackSounds() {
        if windowStaticPlaying { FBAudio.shared.stopSFX("sfxPhonyBoss_WindowStatic"); windowStaticPlaying = false }
        if clawSoundPlaying { FBAudio.shared.stopSFX("sfxFredbearDoor"); clawSoundPlaying = false }
        flashSoundCooldown = 0
    }

    /// Returns true when an attack was started, false when no target was free.
    private func beginAttack(doors: [Bool]) -> Bool {
        if attackKind == 0 {
            windowActive = true
            killTimer = 0.0
            timeToKill = scaled(24, 14, Double(difficulty) / 20)
            flashesLeft = max(1, Int(round(scaled(4, 8, Double(difficulty) / 20))))
            if state.windowOccupant < 0 { state.windowOccupant = Self.bossID }
            // 2.2.3 oFredbearAttack_BackWindow_Step_0: static loop on window attack.
            FBAudio.shared.playLoopedSFX("sfxPhonyBoss_WindowStatic")
            windowStaticPlaying = true
            flashSoundCooldown = 0
            return true
        }
        let sides = [ -1, 1 ].filter { side in
            let idx = side < 0 ? 0 : 1
            guard state.doorOccupant.indices.contains(idx) else { return false }
            return state.doorOccupant[idx] < 0 && !doors[idx]
        }
        guard let side = sides.randomElement() else { return false }
        attackingSide = side
        timeUntilKill = scaled(10, 7, Double(difficulty) / 20)
        let idx = side < 0 ? 0 : 1
        if state.doorOccupant.indices.contains(idx) { state.doorOccupant[idx] = Self.attackID }
        // 2.2.3 oFredbearAttack_Claw_Step_0: door sound on claw spawn.
        FBAudio.shared.playSFX("sfxFredbearDoor")
        clawSoundPlaying = true
        return true
    }

    private func updateClaw(dt: TimeInterval, doors: [Bool]) {
        let sideIdx = attackingSide < 0 ? 0 : 1
        timeUntilKill -= dt
        // Player closes the attacked doorway to push the claw back.
        if doors.indices.contains(sideIdx) && doors[sideIdx] {
            if state.doorOccupant[sideIdx] == Self.attackID { state.doorOccupant[sideIdx] = -1 }
            stopAttackSounds()
            phase = .cooldown
            return
        }
        if timeUntilKill <= 0 {
            if state.doorOccupant[sideIdx] == Self.attackID { state.doorOccupant[sideIdx] = -1 }
            stopAttackSounds()
            phase = .cooldown
            onJumpscare?(Self.attackID, attackingSide)
        }
    }

    private func updateWindow(dt: TimeInterval, flashlight: Bool, flashX: Double) {
        killTimer += dt
        if flashSoundCooldown > 0 { flashSoundCooldown = max(0, flashSoundCooldown - dt) }
        if windowActive, flashlight, abs(flashX) < 150 {
            killTimer -= dt * (3.0 / scaled(12, 8, Double(difficulty) / 20))
            flashesLeft -= 1
            if flashesLeft <= 0 {
                // Repelled: the boss retreats from the window.
                // 2.2.3 oFredbearAttack_BackWindow_Step_0: final hit/retract cue.
                FBAudio.shared.playSFX("sfxIgnitedFreddy_Hit2")
                stopAttackSounds()
                if state.windowOccupant == Self.bossID { state.windowOccupant = -1 }
                phase = .cooldown
                return
            } else if flashSoundCooldown <= 0 {
                // 2.2.3 oFredbearAttack_BackWindow_Step_0: non-final flash hit.
                FBAudio.shared.playSFX("sfxIgnitedFreddy_Hit1")
                flashSoundCooldown = 0.25
            }
        }
        if killTimer > timeToKill {
            stopAttackSounds()
            if state.windowOccupant == Self.bossID { state.windowOccupant = -1 }
            phase = .cooldown
            onJumpscare?(Self.bossID, -1)
        }
    }

    // MARK: Accessors for the office draw/tap layer

    var bossAttackActive: Bool { phase == .attacking && (windowActive || attackingSide != 0) }
    var attackTitle: String {
        windowActive ? "FREDDY BOSS - WINDOW" : "FREDDY BOSS - DOOR"
    }
}

