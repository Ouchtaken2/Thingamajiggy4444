import CoreGraphics
import Foundation

/// Ports the FNAF-2 office-presence group from the 2.2.2 dump:
/// - Toy Chica (8): leaves a cupcake on one of the office sight lines while the
///   monitor is up. Click it before the timer expires.
/// - Withered Freddy (10): walks the hallway, reverses when a closed door
///   blocks him, and builds a kill timer while he waits at an open door.
/// - Withered Bonnie (11): appears in the office while the monitor is down and
///   must be covered with the mask until he withdraws.
/// - Shadow Freddy (17): power-out illusion that flickers the lights and blocks
///   Withered Bonnie from entering while he is in the office.
/// - RWQFSFASXC (18): materializes in the office; the flashlight burns it away
///   before Anger reaches 1.
///
/// Timers use the GML 1/60 s frame step (`dt * 60`). Camera values are
/// zero-based in `FBGameState`; GML camera numbers are one-based.
final class FBWitheredAIManager {

    static let toyChicaID = 8
    static let witheredFreddyID = 10
    static let witheredBonnieID = 11
    static let shadowFreddyID = 17
    static let rwqID = 18

    var onJumpscare: ((Int) -> Void)?
    /// Withered Bonnie calls `disable_camera(1/30)` every Attack frame.
    var onCameraBlocked: (() -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1
    private var levels: [Int: Int] = [:]

    /// One drawable limb/torso piece. Coordinates are native logical 640x360.
    struct Part {
        let set: String
        let rect: CGRect
        let flipped: Bool
        let alpha: CGFloat

        init(_ set: String, _ rect: CGRect, flipped: Bool = false, alpha: CGFloat = 1) {
            self.set = set
            self.rect = rect
            self.flipped = flipped
            self.alpha = alpha
        }
    }

    // MARK: Actors

    final class ToyChica {
        var cupcakePosition = 0        // 1...5, 0 = not placed
        var cooldown: Double = 0       // seconds
        var mode = "None"              // None, Wait, Fadeout
        var deathTimer: Double = 0
        var alpha: Double = 1
        var blinkFrames: Double = 0
        var slot = 0
        var gmlX: Double = 0
        var jumpSide = 0
        var jumped = false
    }

    final class WitheredFreddy {
        var frame: Double = -580
        var direction: Double = 1
        var killTimer: Double = 0
        var delay: Double = 0
        var stepTimer: Double = 40
        var jumped = false
    }

    final class WitheredBonnie {
        var mode = "Reset"             // Reset, Waiting, Attack, Kill
        var timer: Double = 0
        var exposure: Double = 0
        var jumped = false
    }

    final class ShadowFreddy {
        var mode = "Reset"             // Reset, Waiting, PowerOut
        var timer: Double = 0
        var inOffice = false
        var activationTime: Double = 0
        var poweroutDuration: Double = 0
        var spriteAlpha: Double = 1
        var brightness: Double = 0
        var finished = false
    }

    final class RWQ {
        var anger: Double = -0.5
        var frame: Double = 0
        var flashed = false
        var jitter = CGPoint.zero
        var jumped = false
        var fadeInPlaying = false
        var fadeOutPlaying = false
    }

    private let toyChica = ToyChica()
    private let freddy = WitheredFreddy()
    private let bonnie = WitheredBonnie()
    private let shadow = ShadowFreddy()
    private let rwq = RWQ()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        levels = [:]

        toyChica.cupcakePosition = 0
        toyChica.cooldown = 0
        toyChica.mode = "None"
        toyChica.alpha = 1
        toyChica.blinkFrames = 0
        toyChica.slot = 0
        toyChica.gmlX = 0
        toyChica.jumped = false

        freddy.frame = -580
        freddy.direction = 1
        freddy.killTimer = 0
        freddy.delay = 0
        freddy.stepTimer = 40
        freddy.jumped = false

        bonnie.mode = "Reset"
        bonnie.timer = 0
        bonnie.exposure = 0
        bonnie.jumped = false

        shadow.mode = "Reset"
        shadow.timer = 0
        shadow.inOffice = false
        shadow.activationTime = 0
        shadow.poweroutDuration = 0
        shadow.spriteAlpha = 1
        shadow.brightness = 0
        shadow.finished = false

        rwq.anger = -0.5
        rwq.frame = 0
        rwq.flashed = false
        rwq.jitter = .zero
        rwq.jumped = false
        rwq.fadeInPlaying = false
        rwq.fadeOutPlaying = false
        FBAudio.shared.stopSFX("sfxRWQ")
        FBAudio.shared.stopSFX("sfxRWQFade")
    }

    func level(for id: Int) -> Int { levels[id] ?? 0 }

    var isActive: Bool {
        level(for: Self.toyChicaID) > 0 || level(for: Self.witheredFreddyID) > 0
            || level(for: Self.witheredBonnieID) > 0 || level(for: Self.shadowFreddyID) > 0
            || level(for: Self.rwqID) > 0
    }

    // MARK: Update

    func update(
        dt: TimeInterval,
        hour: Int,
        camUp: Bool,
        flashlight: Bool,
        flashX: Double,
        maskDown: Bool,
        doors: [Bool],
        turnedAround: Bool,
        nightmarionneSide: Int? = nil,
        mrHippoInOffice: Bool = false
    ) {
        if hour != appliedHour {
            appliedHour = hour
            levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        }

        updateShadowFreddy(dt: dt, camUp: camUp)
        updateToyChica(dt: dt, camUp: camUp, maskDown: maskDown,
                       nightmarionneSide: nightmarionneSide,
                       mrHippoInOffice: mrHippoInOffice)
        updateFreddy(dt: dt, doors: doors)
        updateBonnie(dt: dt, camUp: camUp, maskDown: maskDown)
        updateRWQ(dt: dt, camUp: camUp, flashlight: flashlight, flashX: flashX,
                  turnedAround: turnedAround)
    }

    // MARK: Toy Chica + cupcake (oToyChica_Step_0 / oCupcake_Step_0)

    private func updateToyChica(dt: TimeInterval, camUp: Bool, maskDown: Bool,
                                nightmarionneSide: Int?,
                                mrHippoInOffice: Bool) {
        let ai = level(for: Self.toyChicaID)
        let t = toyChica

        if camUp {
            if t.cupcakePosition == 0 {
                var position = Int.random(in: 1...5)
                // oToyChica_Step_0 rerolls positions covered by Nightmarionne
                // and by Mr Hippo instead of forcing the centre slot.
                if let side = nightmarionneSide {
                    var guardCount = 0
                    while guardCount < 8 && position != 3
                        && ((side == -1 && Self.cupcakeWallX[position - 1] < 512)
                            || (side == 1 && Self.cupcakeWallX[position - 1] > 1024)) {
                        position = Int.random(in: 1...5)
                        guardCount += 1
                    }
                }
                if mrHippoInOffice {
                    var guardCount = 0
                    while guardCount < 8 && position != 3
                        && Self.cupcakeWallX[position - 1] > 768 {
                        position = Int.random(in: 1...5)
                        guardCount += 1
                    }
                }
                if ai <= 5 {
                    position = 3
                } else if ai <= 10 {
                    position = min(max(position, 2), 4)
                }
                t.cupcakePosition = position
            }
        } else if t.cupcakePosition != 0 {
            if t.mode == "None" && t.cooldown <= 0 && Int.random(in: 1...20) <= ai {
                spawnCupcake()
                // oToyChica_Step_0 sets Cooldown = 15 frames.
                t.cooldown = 15.0 / 60.0
            }
            t.cupcakePosition = 0
        }

        t.cooldown = max(t.cooldown - dt, 0)

        guard t.mode != "None", !t.jumped else { return }

        let steps = dt * 60.0
        if t.mode == "Wait" {
            if Int(ceil(t.deathTimer)) <= 0 {
                t.jumped = true
                onJumpscare?(Self.toyChicaID)
                return
            }
            // Blink frames are cosmetic; oCupcake_Step_0 stores 5 at a time.
            t.blinkFrames -= steps
            if (Int.random(in: 0...29) == 0 && t.blinkFrames <= 0) || t.blinkFrames < -30 {
                t.blinkFrames = 5
                // 2.2.3 oCupcake_Step_0: blink cue (positional/reverb simplified).
                FBAudio.shared.playSFX("sfxCupcakeBlink")
            }
            t.deathTimer -= (camUp ? 2.0 : 1.0) * dt
            // Mask regen only applies to cupcakes left of the office centre.
            if (1344.0 - t.gmlX) > 300 && maskDown {
                t.deathTimer += 0.5 * dt
            }
        } else if t.mode == "Fadeout" {
            t.alpha -= (1.0 / 15.0) * steps
            if t.alpha <= (1.0 / 15.0) {
                t.mode = "None"
                t.alpha = 1
                t.deathTimer = 0
            }
        }
    }

    private func spawnCupcake() {
        let t = toyChica
        let slot = max(1, min(5, t.cupcakePosition))
        t.slot = slot
        t.alpha = 1
        t.blinkFrames = 0
        t.mode = "Wait"
        // oCupcake_Create_0: 15 - (global.AILevels[8] / 2) seconds.
        t.deathTimer = 15.0 - Double(level(for: Self.toyChicaID)) / 2.0
        // `instance_create_layer((CupX + 1088) - 512, ...)`.
        t.gmlX = Self.cupcakeWallX[slot - 1] + 576.0
        // x < 1088 is the left wall, x > 1600 the right wall.
        if t.gmlX < 1088 { t.jumpSide = -1 }
        else if t.gmlX > 1600 { t.jumpSide = 1 }
        else { t.jumpSide = 0 }
        // 2.2.3 oToyChica_Step_0: simple_sound(other.SOUND_Appear=sfxCartoonPop)
        FBAudio.shared.playSFX("sfxCartoonPop")
    }

    /// `oWall_Create_0` -> `ToyChica_CupcakePositions` cup X values.
    private static let cupcakeWallX: [Double] = [10, 93, 723, 1100, 1402]

    /// Native centre for the five `ToyChica_CupcakePositions` sight lines.
    /// The GML world is projected with the same 832-origin mapping as the
    /// Freddy/Bonnie parts, then nudged so the two side-wall slots stay on
    /// screen and clickable.
    private static let cupcakeSlots: [CGPoint] = [
        CGPoint(x: 34, y: 142),
        CGPoint(x: 68, y: 142),
        CGPoint(x: 320, y: 190),
        CGPoint(x: 566, y: 132),
        CGPoint(x: 606, y: 162)
    ]

    var cupcakeVisible: Bool { toyChica.mode != "None" }

    var cupcakeRect: CGRect {
        let t = toyChica
        guard t.slot >= 1, t.slot <= Self.cupcakeSlots.count else { return .zero }
        let centre = Self.cupcakeSlots[t.slot - 1]
        return CGRect(x: centre.x - 20, y: centre.y - 20, width: 40, height: 40)
    }

    var cupcakeSpriteIndex: Int {
        if toyChica.mode == "Fadeout" { return 2 }
        return toyChica.blinkFrames > 0 ? 1 : 0
    }

    /// oCupcake_Step_0: clicking a waiting cupcake starts the fade-out.
    func clickCupcake(at point: CGPoint) -> Bool {
        guard toyChica.mode == "Wait", cupcakeRect.contains(point) else { return false }
        toyChica.mode = "Fadeout"
        toyChica.alpha = 2
        // 2.2.3 oCupcake_Step_0: audio_play_sound(SOUND_Clicked=sfxMarioKick)
        FBAudio.shared.playSFX("sfxMarioKick")
        return true
    }

    var cupcakeAlpha: CGFloat { CGFloat(max(0, min(1, toyChica.alpha))) }

    // MARK: Withered Freddy (oWitheredFreddy_Step_0)

    private func updateFreddy(dt: TimeInterval, doors: [Bool]) {
        let ai = Double(level(for: Self.witheredFreddyID))
        let f = freddy
        guard !f.jumped else { return }

        let steps = dt * 60.0
        if f.frame >= 460 {
            let side = f.direction < 0 ? 0 : 1
            let closed = doors.indices.contains(side) ? doors[side] : false
            let autoblock = state.doorOccupant.indices.contains(side)
                && state.doorOccupant[side] != -1
            if closed || autoblock {
                if !autoblock {
                    // 2.2.3 oWitheredFreddy_Step_0: sfxBlock + SOUND_Blocked (+ token).
                    FBAudio.shared.playSFX("sfxBlock")
                    FBAudio.shared.playSFX("sfxWitheredFreddyBlocked")
                    state.tokens += 1
                }
                f.direction *= -1
                f.frame = -580
                f.delay = autoblock ? 30 : 60
                f.killTimer = 0
                f.stepTimer = 40
            } else if f.killTimer > lerp(180, 90, ai / 20.0) {
                f.jumped = true
                onJumpscare?(Self.witheredFreddyID)
                return
            }
            if !autoblock { f.killTimer += steps }
        } else if f.delay > 0 {
            f.delay = max(0, f.delay - steps)
        } else if ai > 0 {
            let walkSpeed = lerp(0.5, 1.5, ai / 20.0)
            f.frame += walkSpeed * steps
            f.stepTimer -= walkSpeed * steps
            if f.stepTimer <= 0 {
                // 2.2.3 oWitheredFreddy_Step_0: simple_sound(SOUND_Step=sfxMetalFootstep)
                FBAudio.shared.playSFX("sfxMetalFootstep")
                f.stepTimer += 60
            }
        }
    }

    var freddyVisible: Bool {
        level(for: Self.witheredFreddyID) > 0 && !freddy.jumped && freddy.frame > -560
    }

    /// oWitheredFreddy_Draw_0 places the torso at 1344 + Direction * Frame / 2.
    var freddyParts: [Part] {
        guard freddyVisible else { return [] }
        let f = freddy
        let gmlX = 1344.0 + (f.direction * f.frame) / 2.0
        let gmlY = 724.0 - abs(dsin(f.frame * 3.0) * 6.0)
        let tx = px(gmlX)
        let ty = py(gmlY)
        let flip = f.direction < 0
        let armOffset = CGFloat(f.direction) * 34
        return [
            Part("witheredFreddyArmBack",
                 CGRect(x: tx - armOffset - 14, y: ty - 46, width: 28, height: 92), flipped: flip),
            Part("witheredFreddyTorso",
                 CGRect(x: tx - 44, y: ty - 66, width: 88, height: 132), flipped: flip),
            Part("witheredFreddyJaw",
                 CGRect(x: tx - 28, y: ty - 96, width: 56, height: 30), flipped: flip),
            Part("witheredFreddyHead",
                 CGRect(x: tx - 34, y: ty - 140, width: 68, height: 76), flipped: flip),
            Part("witheredFreddyArmFront",
                 CGRect(x: tx + armOffset - 14, y: ty - 50, width: 28, height: 96), flipped: flip)
        ]
    }

    // MARK: Withered Bonnie (oWitheredBonnie_Step_0)

    private func updateBonnie(dt: TimeInterval, camUp: Bool, maskDown: Bool) {
        let ai = Double(level(for: Self.witheredBonnieID))
        let b = bonnie
        guard ai > 0 else {
            b.mode = "Reset"
            b.timer = 0
            b.exposure = 0
            return
        }
        guard !b.jumped else { return }

        let steps = dt * 60.0
        let exposureLimit = lerp(120, 60, ai / 20.0)

        if b.mode == "Reset" {
            b.timer = (1800.0 / (ai + 10.0)) * Double.random(in: 0.8...1.2)
            b.mode = "Waiting"
            b.exposure = 0
        }

        if b.mode == "Waiting" {
            // oShadowFreddy.InOffice blocks the office entry.
            if shadow.inOffice { return }
            if b.timer > 0 {
                b.timer -= dt
            } else if !camUp {
                b.mode = "Attack"
                b.timer = 4
                b.exposure = 0
                // 2.2.3 oWitheredBonnie_Step_0: audio_play_sound(SOUND_Stare=sfxStareStatic)
                FBAudio.shared.playSFX("sfxStareStatic")
                // with (oCamera) StareFrames = 240; disable_camera(1) only
                // drops the monitor when it is already up.
            }
        }

        if b.mode == "Attack" {
            if !(maskDown || camUp) {
                b.exposure += steps
            }
            if b.timer <= 0 {
                if b.exposure > exposureLimit {
                    b.mode = "Kill"
                } else {
                    b.mode = "Reset"
                    state.tokens += 1
                }
            }
            if !camUp {
                b.timer -= dt
            } else {
                // disable_camera(1/30) runs every Attack frame and only has an
                // effect while the monitor is actually up.
                onCameraBlocked?()
            }
        }

        if b.mode == "Kill" && !maskDown {
            b.jumped = true
            onJumpscare?(Self.witheredBonnieID)
        }
    }

    var bonnieVisible: Bool { bonnie.mode == "Attack" || bonnie.mode == "Kill" }

    /// oWitheredBonnie is drawn from 1344/960 with a small idle sway
    /// (`AnimTimer = Timer * -120`).
    var bonnieParts: [Part] {
        guard bonnieVisible else { return [] }
        let sway = dsin(bonnie.timer * -120.0) * 2.0
        let cx = px(1344.0)
        let baseY = py(960.0)
        let headSway = CGFloat(sway)
        return [
            Part("witheredBonnieLegs",
                 CGRect(x: cx - 32, y: baseY - 108, width: 64, height: 108)),
            Part("witheredBonnieArm",
                 CGRect(x: cx - 88, y: baseY - 196, width: 34, height: 92)),
            Part("witheredBonnieWires",
                 CGRect(x: cx + 8, y: baseY - 212, width: 40, height: 74)),
            Part("witheredBonnieTorso",
                 CGRect(x: cx - 38 + headSway, y: baseY - 208, width: 76, height: 112)),
            Part("witheredBonnieHead",
                 CGRect(x: cx - 34 + headSway * 1.4, y: baseY - 286, width: 68, height: 84))
        ]
    }

    // MARK: Shadow Freddy (oShadowFreddy_Step_0)

    private func updateShadowFreddy(dt: TimeInterval, camUp: Bool) {
        let ai = Double(level(for: Self.shadowFreddyID))
        let s = shadow
        guard ai > 0 else {
            s.mode = "Reset"
            s.inOffice = false
            s.brightness = 0
            return
        }
        // oShadowFreddy_CleanUp_0 destroys the actor after one power-out; it
        // does not reset once the illusion has finished for the night.
        guard !s.finished else { return }

        let steps = dt * 60.0

        if s.mode == "Reset" {
            s.activationTime = Double(Int.random(in: 30...240))
            s.mode = "Waiting"
            s.inOffice = false
            s.timer = 0
            s.spriteAlpha = 1
        }

        if s.mode == "Waiting" {
            let timesUp = state.progress >= s.activationTime || ai == 21
            if timesUp && (camUp || ai == 21) {
                if !s.inOffice {
                    // 2.2.3 oShadowFreddy_Step_0: appear laugh.
                    FBAudio.shared.playSFX("voc_ShadowFreddy_Laugh")
                }
                s.inOffice = true
            }
            if s.inOffice && !camUp {
                s.mode = "PowerOut"
                s.poweroutDuration = poweroutDuration(ai: ai)
                s.timer = s.poweroutDuration
                s.spriteAlpha = 1
                s.brightness = state.baseBrightness
                // 2.2.3 oShadowFreddy_Step_0: power out.
                FBAudio.shared.playSFX("sfxPowerDown")
            }
            return
        }

        guard s.mode == "PowerOut" else { return }

        // global.Brightness = min(global.Brightness + 0.005, 1) per step.
        if s.brightness < 1 {
            s.brightness = min(1, s.brightness + 0.005 * steps)
        }

        if s.timer < s.poweroutDuration - 0.5 {
            s.spriteAlpha -= steps / 60.0
            if s.spriteAlpha <= 0 {
                s.inOffice = false
            }
        }

        if s.timer <= 0 && s.timer > -0.5 {
            // sfxPowerOn window: GML rerolls global.Brightness every step.
            if s.timer > 0 - (steps / 60.0) { // first frame entering window (approx)
                // 2.2.3 oShadowFreddy_Step_0: power restored.
                FBAudio.shared.playSFX("sfxPowerOn")
            }
            s.brightness = Double.random(in: 0.5...2)
        } else if s.timer <= -0.5 {
            s.brightness = state.baseBrightness
            s.mode = "Reset"
            s.inOffice = false
            s.spriteAlpha = 1
            s.finished = true
        }

        s.timer -= steps / 60.0
    }

    private func poweroutDuration(ai: Double) -> Double {
        var duration = 10.0 + (ai * 2.5)
        let speedup = max(0.01, state.nightSpeedup)
        duration = lerp(duration, duration / speedup, 0.5)
        if ai == 21 { duration = 360 }
        return duration
    }

    /// Non-nil while oShadowFreddy is driving global.Brightness.
    var shadowLightOverride: Double? {
        shadow.mode == "PowerOut" ? shadow.brightness : nil
    }

    var shadowVisible: Bool { shadow.mode == "PowerOut" && shadow.spriteAlpha > 0 }

    var shadowAlpha: CGFloat { CGFloat(max(0, min(1, shadow.spriteAlpha))) }

    /// oShadowFreddy_Create_0 spawns the office sprite at 1120/448.
    var shadowRect: CGRect {
        let x = px(1120.0)
        let y = py(448.0)
        return CGRect(x: x - 90, y: y + 20, width: 180, height: 250)
    }

    // MARK: RWQFSFASXC (oRWQFSFASXC_Draw_0)

    private func updateRWQ(dt: TimeInterval, camUp: Bool, flashlight: Bool,
                           flashX: Double, turnedAround: Bool) {
        let ai = Double(level(for: Self.rwqID))
        let r = rwq
        guard ai > 0 else {
            r.anger = -0.5
            r.flashed = false
            r.jitter = .zero
            if r.fadeInPlaying { FBAudio.shared.stopSFX("sfxRWQ"); r.fadeInPlaying = false }
            if r.fadeOutPlaying { FBAudio.shared.stopSFX("sfxRWQFade"); r.fadeOutPlaying = false }
            return
        }
        guard !r.jumped else { return }

        let steps = dt * 60.0
        // GML tests abs(o3DMouse.x - 1100) < 256; the native office projects
        // logical X 0...640 onto the 1344-centred 3D range.
        let projectedX = 1344.0 + flashX
        let wasFlashed = r.flashed
        r.flashed = flashlight && r.anger > 0 && abs(projectedX - 1100) < 256
            && !camUp && !turnedAround

        // 2.2.3 oRWQFSFASXC_Draw_0: fade in/out loops (simplified, no gain/positional).
        if r.anger > 0 {
            if !r.fadeInPlaying { FBAudio.shared.playLoopedSFX("sfxRWQ"); r.fadeInPlaying = true }
        } else if r.fadeInPlaying {
            FBAudio.shared.stopSFX("sfxRWQ"); r.fadeInPlaying = false
        }
        if r.flashed {
            if !r.fadeOutPlaying { FBAudio.shared.playLoopedSFX("sfxRWQFade"); r.fadeOutPlaying = true }
        } else if r.fadeOutPlaying {
            FBAudio.shared.stopSFX("sfxRWQFade"); r.fadeOutPlaying = false
        }
        _ = wasFlashed

        let fadeSpeed = ((1 + (ai / 10.0)) / 3.0) * (1 + max(0, state.temperature / 20.0))
        if r.flashed {
            r.anger -= (state.flashlightPower / 180.0) * steps
            if r.anger <= 0 { r.anger = -0.5 }
        } else {
            r.anger += (fadeSpeed / 1200.0) * steps
        }
        r.frame += steps

        // corrupt_offset() jitters every vertex; a small screen-space shake
        // stands in for the shader pass.
        let corruption = (1.0 / max(r.anger, 0.25)) + (r.flashed ? 32.0 : 0.0)
        r.jitter = CGPoint(x: CGFloat(Double.random(in: -corruption...corruption)),
                           y: CGFloat(Double.random(in: -corruption...corruption)))

        if r.anger >= 1 {
            r.jumped = true
            FBAudio.shared.stopSFX("sfxRWQ")
            FBAudio.shared.stopSFX("sfxRWQFade")
            r.fadeInPlaying = false
            r.fadeOutPlaying = false
            onJumpscare?(Self.rwqID)
        }
    }

    var rwqVisible: Bool { rwq.anger > 0 }

    var rwqAlpha: CGFloat {
        CGFloat(max(0.1, min(1, pow(max(0, rwq.anger), 1.5))))
    }

    var rwqSpriteIndex: Int { rwq.flashed ? 1 : 0 }

    var rwqRect: CGRect {
        // oRWQFSFASXC_Create_0 places the ghost near the camera at 55 degrees.
        let base = CGRect(x: 246, y: 58, width: 150, height: 230)
        return base.offsetBy(dx: rwq.jitter.x, dy: rwq.jitter.y)
    }

    // MARK: Projection

    /// The 3D wall projection spans x 832...1856 (`o3DMouseCalculator_Step_0`),
    /// and y 448...960 for the back wall/floor.
    private func px(_ gmlX: Double) -> CGFloat {
        CGFloat((gmlX - 832.0) * 640.0 / 1024.0)
    }

    private func py(_ gmlY: Double) -> CGFloat {
        CGFloat((gmlY - 448.0) * 360.0 / 512.0)
    }

    // MARK: Helpers

    private func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * min(max(t, 0), 1)
    }

    private func dsin(_ degrees: Double) -> Double {
        sin(degrees * .pi / 180)
    }
}
