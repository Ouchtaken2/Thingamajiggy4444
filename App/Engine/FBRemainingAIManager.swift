import Foundation

/// Ports a second remaining-AI group:
/// - Molten Freddy (34): approaches from a hallway and must be stopped by
///   closing the correct door.
/// - Twisted Wolf (36): appears in the office while the monitor is up and must
///   be dismissed by clicking its illusion disc before the timer expires.
final class FBRemainingAIManager {
    static let moltenFreddyID = 34
    static let twistedWolfID = 36

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]

    // MARK: Molten Freddy

    final class MoltenFreddy {
        var attacking = false
        var side = 0
        var frame: Double = 0
        var waitTime: Double = 99
        var reset = true
        var clatterGain: Double = 0
        var doorClosedTime: Double = 0
        var killTime: Double = 6
    }

    // MARK: Twisted Wolf

    final class TwistedWolf {
        var inOffice = false
        var waitToAttack = false
        var rollFailed = true
        var reach: Double = 0
        var reachSpeed: Double = -0.5
        var targetReach: Double = 0
        var frame: Double = 0
        var despawning = false
        var despawnTimer: Double = 0
        var discPosition = 0
        var plushieY: Double = 0
        var plushieSpeed: Double = -5
    }

    private let molten = MoltenFreddy()
    private let twisted = TwistedWolf()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        levels = [:]

        molten.attacking = false
        molten.side = 0
        molten.frame = 0
        molten.reset = true
        molten.clatterGain = 0
        molten.doorClosedTime = 0
        FBAudio.shared.stopSFX("sfxMoltenFreddyClatter")

        twisted.inOffice = false
        twisted.waitToAttack = false
        twisted.rollFailed = true
        twisted.frame = 0
        twisted.despawning = false
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        level(for: Self.moltenFreddyID) > 0 || level(for: Self.twistedWolfID) > 0
    }

    // MARK: Update

    func update(
        dt: TimeInterval,
        hour: Int,
        camUp: Bool,
        cam: Int,
        doors: [Bool]
    ) {
        if hour != appliedHour {
            appliedHour = hour
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        }

        updateMolten(dt: dt, doors: doors)
        updateTwisted(dt: dt, camUp: camUp)
    }

    // MARK: Molten Freddy

    private func updateMolten(dt: TimeInterval, doors: [Bool]) {
        let ai = Double(level(for: Self.moltenFreddyID))
        guard ai > 0 else {
            if molten.attacking { FBAudio.shared.stopSFX("sfxMoltenFreddyClatter") }
            molten.attacking = false
            molten.reset = true
            return
        }

        if molten.reset {
            molten.waitTime = lerp(30, 15, ai / 20.0) * Double.random(in: 0.8...1.2)
            molten.reset = false
            molten.attacking = false
            molten.frame = 0
            molten.clatterGain = 0
            molten.doorClosedTime = 0
        }

        if !molten.attacking {
            molten.clatterGain = max(0, molten.clatterGain - dt * 0.5)
            molten.frame += dt
            if molten.frame > molten.waitTime {
                let side = findAvailableDoorway()
                if side != 0 {
                    molten.side = side
                    molten.frame = 0
                    molten.attacking = true
                    molten.clatterGain = 0
                    molten.doorClosedTime = 0
                    let index = side < 0 ? 0 : 1
                    if state.doorOccupant.indices.contains(index) {
                        state.doorOccupant[index] = Self.moltenFreddyID
                    }
                    // 2.2.3 oMoltenFreddy_Step_0: audio_play_sound_on(CoolEmitter, SOUND_Approach=sfxMoltenFreddyClatter)
                    FBAudio.shared.playLoopedSFX("sfxMoltenFreddyClatter")
                }
            }
        } else {
            molten.killTime = lerp(6, 2, ai / 20.0)
            molten.clatterGain = min(1, molten.clatterGain + dt / max(0.1, molten.killTime))
            molten.frame += dt

            let sideIndex = molten.side < 0 ? 0 : 1
            if sideIndex < doors.count && doors[sideIndex] {
                molten.doorClosedTime += dt
                if molten.doorClosedTime >= 0.5 || molten.frame > molten.killTime {
                    // 2.2.3 oMoltenFreddy_Step_0: simple_sound(sfxBlock,...) + block_tokens()
                    FBAudio.shared.stopSFX("sfxMoltenFreddyClatter")
                    FBAudio.shared.playSFX("sfxBlock")
                    blockTokens()
                    if sideIndex < state.doorOccupant.count {
                        state.doorOccupant[sideIndex] = -1
                    }
                    molten.reset = true
                }
            } else if molten.frame > molten.killTime {
                FBAudio.shared.stopSFX("sfxMoltenFreddyClatter")
                onJumpscare?(Self.moltenFreddyID)
            } else {
                molten.doorClosedTime = 0
            }
        }
    }

    private func findAvailableDoorway() -> Int {
        let leftFree = state.doorOccupant.indices.contains(0) && state.doorOccupant[0] == -1
        let rightFree = state.doorOccupant.indices.contains(1) && state.doorOccupant[1] == -1
        if leftFree && rightFree {
            return Bool.random() ? -1 : 1
        }
        if leftFree { return -1 }
        if rightFree { return 1 }
        return 0
    }

    // MARK: Twisted Wolf

    private func updateTwisted(dt: TimeInterval, camUp: Bool) {
        let ai = Double(level(for: Self.twistedWolfID))
        guard ai > 0 else {
            twisted.inOffice = false
            twisted.waitToAttack = false
            return
        }

        if !twisted.waitToAttack && camUp && !twisted.inOffice && !twisted.despawning && !twisted.rollFailed && twisted.frame > 5 {
            if Int.random(in: 0...max(1, 35 - Int(ai))) > 10 {
                twisted.rollFailed = true
            } else {
                twisted.waitToAttack = true
            }
        }
        if !camUp && !twisted.inOffice {
            twisted.rollFailed = false
        }

        if twisted.waitToAttack && !camUp {
            twisted.inOffice = true
            twisted.reach = 0
            twisted.reachSpeed = -0.5
            twisted.targetReach = 0
            twisted.discPosition = Int.random(in: 0...5)
            twisted.frame = 0
            twisted.waitToAttack = false
            // 2.2.3 oTwistedWolf_Step_0: audio_play_sound(SOUND_Appear=sfxWindowScare)
            FBAudio.shared.playSFX("sfxWindowScare")
        }

        if twisted.inOffice {
            twisted.reachSpeed = lerp(twisted.reachSpeed, (1 - twisted.reach) * 0.05, 0.25)
            twisted.reach += (twisted.reachSpeed + 0.01) * dt * 60.0
            twisted.frame += dt

            let waitTime = lerp(300, 120, ai / 20.0) / 60.0
            if twisted.frame > waitTime {
                onJumpscare?(Self.twistedWolfID)
            }
        }

        if twisted.despawning {
            twisted.despawnTimer -= dt
            twisted.plushieY += twisted.plushieSpeed * dt * 60.0
            twisted.plushieSpeed += 0.5 * dt * 60.0
            if twisted.despawnTimer <= 0 {
                twisted.despawning = false
            }
        }
    }

    func clickTwisted(at point: CGPoint, in bounds: CGRect) -> Bool {
        guard twisted.inOffice && !twisted.despawning else { return false }
        let rect = twistedDiscRect(in: bounds)
        guard rect.contains(point) else { return false }

        twisted.despawning = true
        twisted.despawnTimer = 1.0
        twisted.inOffice = false
        twisted.plushieY = 0
        twisted.plushieSpeed = -5
        // 2.2.3 oTwistedWolf_Step_0: SOUND_Clicked=sfxMarioKick, SOUND_Vanish=sfxBitKnockout
        FBAudio.shared.playSFX("sfxMarioKick")
        FBAudio.shared.playSFX("sfxBitKnockout")
        blockTokens()
        return true
    }

    var twistedDiscRect: CGRect {
        // Logical 640x360 office coordinates.
        return CGRect(x: 290, y: 150, width: 60, height: 60)
    }

    func twistedDiscRect(in bounds: CGRect) -> CGRect {
        // The office view is scaled by the host; keep a stable center hit area.
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        return CGRect(x: center.x - 30, y: center.y - 30, width: 60, height: 60)
    }

    var moltenSide: Int { molten.side }
    var moltenAttacking: Bool { molten.attacking }
    var twistedInOffice: Bool { twisted.inOffice }

    private func blockTokens() {
        // Native has no token economy hook here; keep the call for parity.
    }

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * min(max(t, 0), 1)
    }
}
