import Foundation

/// Ports the Nightmare/FNAF-4 group:
/// - Plushtrap (21): monitor-flip window threat. Flash the hallway he commits to
///   while the door is open to scare him; wrong timing or an open door kills.
/// - Nightmare Fredbear (22): heat pressure. High temperature closes his jaw.
/// - Nightmare BB (23): camera pop-up. Repeated clicks remove him before timeout.
/// - Nightmarionne (24): descends in office; looking at him raises Aggro.
///
/// All timers follow the GML 1/60 s frame cadence. Camera values are converted
/// at the boundary: GML `global.Cam` is one-based, `FBGameState.cam` is zero.
final class FBNightmareAIManager {

    static let plushtrapID = 21
    static let nightmareFredbearID = 22
    static let nightmareBBID = 23
    static let nightmarionneID = 24

    var onJumpscare: ((Int) -> Void)?
    var onPlushtrapScare: (() -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]

    // MARK: Plushtrap

    final class Plushtrap {
        var mode = "Wait"        // Wait, WaitForFlip, Window, Door, KILL
        var timer: Double = 0
        var exposure: Double = 0
        var x: Double = 320
        var y: Double = -2000
        var angle: Double = 30
        var earAngle: Double = 30
        var move = false
        var xSpeed: Double = -4
        var side = 1             // -1 / 1
        var anger: Double = 0
        var door = 0             // 0 left, 1 right
        var cooldown: Double = 0
        var jumped = false
    }

    // MARK: Nightmare Fredbear

    final class NightmareFredbear {
        var level: Double = 0
        var jumped = false
    }

    // MARK: Nightmare BB

    final class NightmareBB {
        var active = false
        var waitForFlip = true
        var canSpawn = false
        var camera = 0           // one-based GML camera
        var previousCamera = 0
        var frame: Double = 0
        var hitsLeft = 10
        var heightSpeed: Double = 0
        var height: Double = 0
        var shakiness: Double = 0
        var jumped = false
    }

    // MARK: Nightmarionne

    final class Nightmarionne {
        var mode = "Idle"        // Idle, Descend, Return
        var timer: Double = 0
        var swingTimer: Double = 0
        var bounceFrame: Double = 900
        var headState = 1         // 0 visible/scary, 1 hidden face
        var returnDegree: Double = 1
        var aggro: Double = 0
        var height: Double = -600
        var angle: Double = 0
        var lookedAt = false
        var side = Bool.random() ? -1 : 1
        var randomValue = Double.random(in: 0.8...1.2)
        var jumped = false
    }

    private(set) var plushtrap = Plushtrap()
    private(set) var fredbear = NightmareFredbear()
    private(set) var nightmareBB = NightmareBB()
    private(set) var nightmarionne = Nightmarionne()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        levels = [:]

        plushtrap = Plushtrap()
        fredbear = NightmareFredbear()
        nightmareBB = NightmareBB()
        nightmarionne = Nightmarionne()
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        level(for: Self.plushtrapID) > 0 || level(for: Self.nightmareFredbearID) > 0
            || level(for: Self.nightmareBBID) > 0 || level(for: Self.nightmarionneID) > 0
    }

    /// 0...1 jaw closure for the camera overlay. GML writes `power(FredbearLevel,1.5)`.
    var fredbearJawLevel: Double {
        pow(max(0, min(1, fredbear.level)), 1.5)
    }

    // MARK: Update

    func update(
        dt: TimeInterval,
        hour: Int,
        camUp: Bool,
        gmlCam: Int,
        flashlight: Bool,
        flashX: Double,
        doors: [Bool],
        turnedAround: Bool
    ) {
        if hour != appliedHour {
            appliedHour = hour
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        }

        updatePlushtrap(dt: dt, camUp: camUp, flashlight: flashlight, flashX: flashX, doors: doors)
        updateFredbear(dt: dt)
        updateNightmareBB(dt: dt, camUp: camUp, gmlCam: gmlCam)
        updateNightmarionne(dt: dt, camUp: camUp, flashX: flashX, turnedAround: turnedAround)
    }

    // MARK: Plushtrap (oPlushtrap_Step_0)

    private func updatePlushtrap(dt: TimeInterval, camUp: Bool, flashlight: Bool,
                                 flashX: Double, doors: [Bool]) {
        let ai = Double(level(for: Self.plushtrapID))
        let p = plushtrap
        guard ai > 0 else {
            p.mode = "Wait"
            p.cooldown = 0
            return
        }
        if p.jumped { return }

        let frames = dt * 60.0

        if p.mode == "Wait" && camUp {
            p.mode = "WaitForFlip"
        } else if p.mode == "WaitForFlip" && !camUp {
            if p.cooldown > 0 {
                p.mode = "Wait"
            } else {
                p.mode = "Window"
                p.x = 160
                p.y = 0
                p.angle = 30
                p.xSpeed = -4
                p.earAngle = 30
                if Double.random(in: 0...2) > 1 {
                    p.side = 1; p.door = 1
                } else {
                    p.side = -1; p.door = 0
                }
                // 2.2.3 oPlushtrap_Step_0: simple_sound(sfxPlushtrapScrape, 500*Side, ...)
                FBAudio.shared.playSFX("sfxPlushtrapScrape")
            }
        } else if p.mode == "Window" {
            p.move = true
        } else if p.mode == "Door" && !p.move
            && ((flashlight && abs(flashX) > 400 && abs(flashX) < 620)) {
            if doors.indices.contains(p.door) && doors[p.door] == false {
                if sign(flashX) != Double(p.side * -1) {
                    p.mode = "KILL"
                    p.timer = 0
                } else {
                    p.cooldown = lerp(16, 8, ai / 20.0)
                    // 2.2.3 oPlushtrap_Step_0: reverb_sound(SOUND_Caught=voc_Plushtrap_ACK) on scare.
                    FBAudio.shared.playSFX("voc_Plushtrap_ACK")
                    onPlushtrapScare?()
                }
                p.move = true
                p.x = -400
                p.anger = 0
            }
        } else if p.mode == "KILL" {
            p.timer += 1
            if p.timer > 10 {
                p.jumped = true
                onJumpscare?(Self.plushtrapID)
            }
        }

        if p.mode == "Door" && !p.move {
            p.anger += 1.0 / 60.0
            if doors.indices.contains(p.door) && doors[p.door] {
                p.anger -= 1.0 / 60.0
            }
            if p.anger > (5 - ((ai / 20.0) * 3)) {
                p.jumped = true
                onJumpscare?(Self.plushtrapID)
            }
        }

        if p.move {
            p.x += p.xSpeed
            if p.xSpeed < 0 {
                p.y -= p.xSpeed / 2
                p.angle += p.xSpeed / 2
                if p.mode == "Door" {
                    p.angle = 90 + Double(Int.random(in: -2...2)) * p.xSpeed
                }
                p.earAngle += p.xSpeed
            } else {
                p.y += (0 - p.y) / 15
                p.angle += (90 - p.angle) / 20
                p.earAngle += ((15 - p.angle - p.earAngle) / 20)
            }
            p.xSpeed += 0.75
            if p.mode == "Window" {
                p.xSpeed += (1.0 * (ai / 20.0)) - 0.25
            }
            if p.x > 320 && p.mode == "Window" {
                p.mode = "Door"
                p.x = -301
                p.y = 0
                p.angle = 75
                p.earAngle = 60
                p.side *= -1
                p.xSpeed = -8
                p.move = false
            } else if p.mode == "Door" && p.x > -300 {
                p.mode = "Wait"
                p.move = false
            }
        }

        p.cooldown = max(p.cooldown - 1.0 / 60.0, 0)
        _ = frames
    }

    // MARK: Nightmare Fredbear (oNightmareFredbear_Step_0)

    private func updateFredbear(dt: TimeInterval) {
        let ai = Double(level(for: Self.nightmareFredbearID))
        let f = fredbear
        guard ai > 0 else {
            f.level = max(f.level - dt / 2.0, 0)
            return
        }
        if f.jumped { return }

        let tempLimit = 30.0 - ai
        let timeToKill = max(0.1, 10.0 - (ai / 4.0))
        if state.temperature > tempLimit {
            f.level += dt / timeToKill
        } else {
            f.level = max(f.level - dt / 2.0, 0)
        }
        f.level = min(max(f.level, 0), 1)

        if f.level >= 1 {
            f.jumped = true
            onJumpscare?(Self.nightmareFredbearID)
        }
    }

    // MARK: Nightmare BB (oNightmareBB_Step_0)

    private func updateNightmareBB(dt: TimeInterval, camUp: Bool, gmlCam: Int) {
        let ai = Double(level(for: Self.nightmareBBID))
        let bb = nightmareBB
        guard ai > 0 else {
            bb.active = false
            return
        }
        if bb.jumped { return }

        if !camUp && !bb.active {
            bb.waitForFlip = true
            bb.canSpawn = true
        }

        let camChanged = gmlCam != bb.previousCamera
        let shouldTrySpawn = bb.canSpawn && camUp
            && ((bb.waitForFlip && true) || camChanged)
        // GML: (WaitForFlip==true && oCamera.CamAlpha<1) || (Cam changed && Cameras)
        // Native has no cam fade; treat monitor up after flip as ready.
        if shouldTrySpawn && (bb.waitForFlip || camChanged) {
            var canAppear = Int.random(in: 0...max(0, Int(round(lerp(5, 1, ai / 20.0))))) == 0
            if gmlCam == 0 { canAppear = false }
            if canAppear {
                bb.frame = 0
                bb.hitsLeft = Int(round(lerp(3, 8, ai / 20.0)))
                bb.camera = gmlCam
                bb.heightSpeed = 0
                bb.height = 0
                bb.active = true
                bb.canSpawn = false
                bb.shakiness = 0
                // 2.2.3 oNightmareBB_Step_0: scare + random appear voice.
                FBAudio.shared.playSFX("sfxWindowScare")
                let appear = ["voc_NightmareBB_Laugh1","voc_NightmareBB_Laugh2","voc_NightmareBB_Laugh3"]
                FBAudio.shared.playSFX(appear.randomElement() ?? appear[0])
            }
            bb.waitForFlip = false
            bb.previousCamera = gmlCam
        }

        if bb.hitsLeft == 0 {
            if bb.active {
                // 2.2.3 oNightmareBB_Step_0: slip + random leave voice.
                FBAudio.shared.playSFX("sfxCartoonHitSlip")
                let leave = ["voc_NightmareBB_Leave1","voc_NightmareBB_Leave2","voc_NightmareBB_Leave3"]
                FBAudio.shared.playSFX(leave.randomElement() ?? leave[0])
                bb.active = false
            }
            if bb.height > -400 {
                bb.height += bb.heightSpeed
                bb.heightSpeed -= 2
            }
        }

        if bb.active {
            bb.frame += dt
            let limit = lerp(10, 3, ai / 20.0)
            if bb.frame > limit {
                bb.jumped = true
                onJumpscare?(Self.nightmareBBID)
            }
        }

        bb.shakiness += (0 - bb.shakiness) / 10
    }

    /// Click on Nightmare BB while viewing his camera. Returns true if a hit landed.
    func clickNightmareBB(gmlCam: Int) -> Bool {
        let bb = nightmareBB
        guard bb.active, bb.hitsLeft > 0, gmlCam == bb.camera else { return false }
        bb.shakiness += 10
        bb.hitsLeft -= 1
        bb.frame = max(bb.frame - 1.0 / 60.0, 0)
        // 2.2.3 oNightmareBB_Step_0: smack + random hurt voice on hit.
        let smack = ["sfxPunch1","sfxPunch2","sfxPunch3"]
        let hurt = ["voc_NightmareBB_Hurt1","voc_NightmareBB_Hurt2","voc_NightmareBB_Hurt3","voc_NightmareBB_Hurt4","voc_NightmareBB_Hurt5"]
        FBAudio.shared.playSFX(smack.randomElement() ?? smack[0])
        FBAudio.shared.playSFX(hurt.randomElement() ?? hurt[0])
        if bb.hitsLeft == 0 {
            bb.heightSpeed = 10
            // block_tokens() GML equivalent handled by game state economy elsewhere.
        }
        return true
    }

    // MARK: Nightmarionne (oNightmarionne_Step_0)

    private func updateNightmarionne(dt: TimeInterval, camUp: Bool, flashX: Double,
                                     turnedAround: Bool) {
        let ai = Double(level(for: Self.nightmarionneID))
        let n = nightmarionne
        guard ai > 0 else {
            n.mode = "Idle"
            n.height = -600
            n.aggro = 0
            return
        }
        if n.jumped { return }

        let frames = dt * 60.0
        let bodyY = (dcos(n.swingTimer * 4) * -512) / (1 + (n.swingTimer / 5))
        let bounceOffset = (dsin(n.bounceFrame) * 20) / (Double(floor(n.bounceFrame / 90) * 2) + 1)
        _ = bodyY
        _ = bounceOffset

        if n.bounceFrame == 90 {
            n.headState = 0
        }

        if n.mode == "Descend" {
            n.height = bodyY
        }

        let armSquish = 15 + (60 * n.aggro)
        n.angle = (dsin(n.swingTimer) * 5) + (n.aggro * n.aggro * Double.random(in: -3...3))
        _ = armSquish

        // GML LookedAt: abs(o3DMouse.x - (1344 + 512*Side)) < 360 && !HeadState && !CamUp && !TurnedAround
        n.lookedAt = abs(flashX - (512.0 * Double(n.side))) < 360
            && n.headState == 0 && !camUp && !turnedAround

        let waitTime = (45.0 - (ai * 1.5)) * n.randomValue * 60.0

        if n.mode == "Descend" {
            n.swingTimer += 2 * (1 + (n.aggro * 3))
            if Int(n.timer) == 60 {
                n.bounceFrame = 0
            }
            if n.timer > (60 * lerp(4, 8, ai / 20.0)) {
                n.mode = "Return"
                n.timer = 0
                // 2.2.3 oNightmarionne_Step_0: audio_sound_gain(SOUND_Garble,0,500) on return.
                FBAudio.shared.stopSFX("sfxNightmarionneGarble")
            }
            if n.aggro > 1 {
                n.jumped = true
                onJumpscare?(Self.nightmarionneID)
            }
        } else if n.mode == "Return" {
            let swingMod = (n.swingTimer.truncatingRemainder(dividingBy: 180)) + 900
            n.swingTimer += (900 - swingMod) / 10
            n.returnDegree += (0 - n.returnDegree) / 10
            n.height = dcos(n.timer * 4) * 512 * (n.timer / 30)
            n.aggro -= n.aggro / 10
            if n.height <= -512 {
                n.mode = "Idle"
                n.timer = 0
                n.swingTimer = 0
                n.randomValue = Double.random(in: 0.8...1.2)
                n.side *= -1
            }
        }

        if n.mode == "Idle" {
            n.height = -600
            FBAudio.shared.stopSFX("sfxNightmarionneGarble")
            if n.timer > waitTime {
                n.swingTimer = 0
                n.bounceFrame = 900
                n.headState = 1
                n.timer = 0
                n.mode = "Descend"
                n.returnDegree = 1
                n.aggro = 0
                n.height = -512
                // 2.2.3 oNightmarionne_Step_0: SOUND_Appear on descend start.
                FBAudio.shared.playSFX("sfxNightmarionneAppear")
                FBAudio.shared.playLoopedSFX("sfxNightmarionneGarble")
            }
        }

        if n.lookedAt {
            n.aggro += (1.0 / 60.0) / lerp(2.5, 1.25, ai / 20.0)
        }

        n.bounceFrame = min(n.bounceFrame + 15, 900)
        if ai > 0 {
            n.timer += 1
        }
        _ = frames
    }

    // MARK: Helpers

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * min(max(t, 0), 1)
    }

    private func sign(_ value: Double) -> Double {
        if value > 0 { return 1 }
        if value < 0 { return -1 }
        return 0
    }

    private func dcos(_ degrees: Double) -> Double {
        cos(degrees * .pi / 180)
    }

    private func dsin(_ degrees: Double) -> Double {
        sin(degrees * .pi / 180)
    }
}
