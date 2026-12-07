import Foundation

/// Captain Cobalt (76) - 2.2.3 GML: oCaptainCobalt_*, oCaptainCobalt_Puppet_*.
/// Periodically summons simplified puppet pirates at office doorways. Puppets
/// build a kill timer unless blocked by a closed matching door. Flashlight
/// (monitor down, aimed) stuns/flashes puppets; enough kill timer reaching zero
/// unblocked -> jumpscare. No 3D rig, no audio, no secret puppet variants.
final class FBCaptainCobaltManager {
    static let id = 76

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    struct Puppet {
        var identity: Int // 0...4 simplified pirate types
        var side: Int // -1 left, 1 right
        var killTimer: Double
        var flashMeter: Double = 0
        var flashed: Bool = false
        var hp: Int = 1
        var killSpeed: Double = 1.0
        var flashSpeed: Double = 999.0
    }
    private(set) var puppets: [Puppet] = []
    private(set) var puppetCountdown: Double = 0
    private(set) var puppetsToSummon: Int = 0
    private(set) var currentRotationSlot: Int = 0
    private var puppetRotation: [Int] = [0,1,2,3].shuffled()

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
        puppets = []
        puppetsToSummon = 0
        currentRotationSlot = 0
        puppetRotation = [0,1,2,3].shuffled()
        FBAudio.shared.stopSFX("sfxFreddleScreech")
        let ai = state.aiLevels[Self.id]
        puppetCountdown = (36.0 - 14.0 * Double(ai) / 20.0) * Double.random(in: 0.8...1.2) * Double.random(in: 0.75...1.0)
    }

    func update(dt: TimeInterval, hour: Int, flashlight: Bool, flashX: Double, camUp: Bool, doors: [Bool]) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { puppets = []; FBAudio.shared.stopSFX("sfxFreddleScreech"); return }

        let step = dt * 60.0
        puppetCountdown -= dt

        if puppetCountdown <= 0 && puppets.count < 9 {
            let lower = 0.5 + 2.0 * Double(ai) / 20.0
            let upper = 1.5 + 2.0 * Double(ai) / 20.0
            if puppetsToSummon == 0 {
                puppetsToSummon = max(1, Int(round(Double.random(in: lower+0.01...upper-0.01))))
            }
            let identity = puppetRotation[currentRotationSlot % puppetRotation.count]
            let side: Int = puppets.count % 2 == 0 ? -1 : 1
            puppets.append(makePuppet(identity: identity, side: side, ai: ai))
            puppetsToSummon -= 1
            if puppetsToSummon == 0 {
                puppetCountdown = (36.0 - 14.0 * Double(ai) / 20.0) * Double.random(in: 0.8...1.2)
            } else {
                puppetCountdown = Double.random(in: 0.25...0.5)
            }
            currentRotationSlot += 1
            if currentRotationSlot >= puppetRotation.count {
                puppetRotation.shuffle()
                currentRotationSlot = 0
            }
            // 2.2.3 oCaptainCobalt_Puppet_*: popup cue (voicelines omitted).
            FBAudio.shared.playSFX("sfxCartoonPop")
            FBAudio.shared.playLoopedSFX("sfxFreddleScreech")
        }

        // Update puppets
        for i in puppets.indices.reversed() {
            updatePuppet(at: i, step: step, flashlight: flashlight, flashX: flashX, camUp: camUp, doors: doors, ai: ai)
            if i < puppets.count && puppets[i].flashed {
                // retract + remove after brief flashed state
                puppets[i].killTimer += step
                if puppets[i].killTimer <= -15 { puppets.remove(at: i) }
            }
        }

        // Cleanup
        puppets.removeAll { $0.killTimer <= -999 }
        if puppets.isEmpty { FBAudio.shared.stopSFX("sfxFreddleScreech") }
    }

    private func updatePuppet(at i: Int, step: Double, flashlight: Bool, flashX: Double, camUp: Bool, doors: [Bool], ai: Int) {
        guard i < puppets.count else { return }
        let p = puppets[i]
        let blockedByDoor = (p.side < 0 && doors.first == true) || (p.side > 0 && doors.count > 1 && doors[1])
        if p.flashed { return }

        if !blockedByDoor {
            puppets[i].killTimer -= p.killSpeed * step / 60.0
        }
        // Simplified flashlight hit test in office logical coordinates.
        let puppetX = p.side < 0 ? 120.0 : 520.0
        let hitDist = abs(flashX - (puppetX - 320.0) * 2.0)
        let flashlightHit = flashlight && !camUp && hitDist < 100.0
        if flashlightHit {
            puppets[i].flashMeter += p.flashSpeed / 20.0 * step / 60.0
        }
        if puppets[i].flashMeter >= 1.0 {
            puppets[i].flashed = true
            puppets[i].hp -= 1
            puppets[i].flashMeter = 0
            if puppets[i].hp <= 0 { puppets[i].killTimer = -1 }
            // 2.2.3 oCaptainCobalt_Puppet_*: scare/screech on flash (simplified).
            FBAudio.shared.playSFX("sfxFreddleScare")
        }
        // Kill check: unblocked kill timer expired.
        if puppets[i].killTimer <= 0 && !blockedByDoor && !puppets[i].flashed {
            FBAudio.shared.stopSFX("sfxFreddleScreech")
            onJumpscare?(Self.id)
            puppets[i].killTimer = -999
        }
    }

    private func makePuppet(identity: Int, side: Int, ai: Int) -> Puppet {
        let killSpeed: Double
        var flashSpeed: Double = 999.0
        switch identity {
        case 1: killSpeed = 0.75; flashSpeed = 1.0
        case 2: killSpeed = 1.5
        case 3: killSpeed = 1.0
        case 4: killSpeed = 0.5; flashSpeed = 0.5
        default: killSpeed = 1.0
        }
        return Puppet(identity: identity, side: side,
                       killTimer: 16.0 - 8.0 * Double(ai) / 20.0,
                       killSpeed: killSpeed, flashSpeed: flashSpeed)
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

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

