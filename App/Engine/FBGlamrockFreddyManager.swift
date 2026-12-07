import Foundation

/// Glamrock Freddy (66) - 2.2.3 GML: oGlamrockFreddy_*.
/// Walks to an available doorway, leans in with quips. If the door is closed on
/// him while leaning in, Gregory is unleashed (jumpscare after delay). Simplified
/// native port: no 3D body rig/audio quips, placeholder door overlay.
final class FBGlamrockFreddyManager {
    static let id = 66

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    private(set) var side: Int = 0 // -1 left, 1 right, 0 none
    private(set) var position: Double = 0 // 0 far, 1 leaning in
    private(set) var leaningIn = false
    private(set) var hit = false
    private(set) var functionallyHit = false
    private(set) var timeToApproach: Double = 999
    private(set) var stepPosition: Double = 0
    private(set) var reverseWalk = false
    private(set) var jumpscareTimer: Double = -1
    private var footstepCooldown: Double = 0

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
        side = 0
        position = 0
        leaningIn = false
        hit = false
        functionallyHit = false
        timeToApproach = 999
        stepPosition = 0
        reverseWalk = false
        jumpscareTimer = -1
        footstepCooldown = 0
    }

    func update(dt: TimeInterval, hour: Int) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }

        if jumpscareTimer >= 0 {
            jumpscareTimer -= dt
            if jumpscareTimer <= 0 {
                jumpscareTimer = -1
                let s = side
                side = 0
                if s != 0 { clearDoorway(s) }
                onJumpscare?(Self.id)
            }
            return
        }

        let walkDuration = 3.0 - 1.5 * Double(ai) / 20.0
        if timeToApproach == 999 {
            setTimeToApproach(ai: ai)
            timeToApproach *= Double.random(in: 0.7...1.0)
        }

        timeToApproach -= dt

        if !leaningIn && position < 0 {
            position = 0
        }

        if timeToApproach <= 0 {
            if stepPosition <= 0 && side == 0 {
                if let s = findAvailableDoorway() {
                    side = s
                    occupyDoorway(s)
                    reverseWalk = false
                    stepPosition = 0
                    footstepCooldown = 0
                    // 2.2.3 oGlamrockFreddy_Step_0: approach footstep (simplified).
                    FBAudio.shared.playSFX("sfxGlamrockFreddy_Footstep1")
                } else {
                    timeToApproach = 1.0
                }
            }
            if side != 0 {
                let dir = reverseWalk ? -1.0 : 1.0
                stepPosition += dt / max(0.5, walkDuration) * dir
                footstepCooldown -= dt
                if footstepCooldown <= 0 && stepPosition > 0.05 && stepPosition < 0.95 {
                    footstepCooldown = 0.45
                    FBAudio.shared.playSFX(reverseWalk ? "sfxGlamrockFreddy_Footstep2" : "sfxGlamrockFreddy_Footstep1")
                }
                if !leaningIn {
                    if stepPosition >= 1.0 {
                        let doorIdx = side < 0 ? 0 : 1
                        if state.doors[doorIdx] {
                            // Door closed: reverse walk, drain power, clear.
                            reverseWalk = true
                            timeToApproach = 2.0
                            stepPosition = 0.99
                            state.power = max(-999, state.power - 5)
                            clearDoorway(side)
                            side = 0
                        } else {
                            leaningIn = true
                            position = 0
                            // 2.2.3 oGlamrockFreddy_Step_0: lean servo.
                            FBAudio.shared.playSFX("sfxServo")
                        }
                    } else if stepPosition <= 0 && reverseWalk {
                        clearDoorway(side)
                        side = 0
                        reverseWalk = false
                        setTimeToApproach(ai: ai)
                    }
                }
            }
        }

        if leaningIn && !functionallyHit {
            // Lean in; if player closes door, slam() is triggered via onDoorClosed.
            position += (1.0 - position) * 0.15 * dt * 60
            if position > 0.99 { position = 1.0 }
            // If quip finished (simplified timer), leave.
            if timeToApproach <= -4.0 {
                leaningIn = false
                clearDoorway(side)
                side = 0
                position = 0
                setTimeToApproach(ai: ai)
            }
        }

        if functionallyHit {
            let doorIdx = side < 0 ? 0 : 1
            state.doors[doorIdx] = false
        }

        if hit {
            position = min(1.0, position + 0.05 * dt * 60)
        }
    }

    func onDoorClosed(side doorSide: Int) {
        let s = doorSide == 0 ? -1 : 1
        guard side == s, leaningIn, !functionallyHit else { return }
        // GML slam()
        hit = true
        functionallyHit = true
        leaningIn = false
        jumpscareTimer = 2.0 // 120 frames at 60fps
        // 2.2.3 oGlamrockFreddy_Step_0: slam sounds.
        FBAudio.shared.playSFX("sfxMetalImpact")
        FBAudio.shared.playSFX("sfxScoop")
    }

    var isVisible: Bool { state.aiLevels[Self.id] > 0 && side != 0 }
    var doorSide: Int { side }

    private func setTimeToApproach(ai: Int) {
        timeToApproach = (40.0 - 20.0 * Double(ai) / 20.0) * Double.random(in: 0.8...1.1)
        stepPosition = 0
    }

    private func findAvailableDoorway() -> Int? {
        let candidates = [-1, 1].filter { s in
            let idx = s < 0 ? 0 : 1
            return state.doorOccupant[idx] < 0
        }
        return candidates.randomElement()
    }

    private func occupyDoorway(_ s: Int) {
        state.doorOccupant[s < 0 ? 0 : 1] = Self.id
    }

    private func clearDoorway(_ s: Int) {
        let idx = s < 0 ? 0 : 1
        if state.doorOccupant[idx] == Self.id { state.doorOccupant[idx] = -1 }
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
}
