import Foundation

/// Custom-night office minigame threats from the 2.2.3 export:
/// - Coffee (40, oCoffee_*): pong math tablet. The pointer moves the paddle and
///   a missed ball drains office power.
/// - Animdude (41, oAnimdude_*): simplified platformer window. Tap to jump over
///   scrolling obstacles; lost lives end in a jumpscare.
/// - Security (50, oSecurity_*): simplified RPG mini-window. FIGHT/HEAL commands
///   against the attacker before its attack timer lands.
/// - DJ Music Man (87, oDJMusicMan_*): simplified rhythm door sequence. Tap the
///   door buttons on the beat; incomplete tracks raise the failure counter.
/// - Foxy.EXE (89, oFoxyEXE_*): glitch-screen anomalies; click the fakes before
///   the aggro counter reaches the kill threshold.
final class FBMicMinigameThreatManager {
    static let coffeeID = 40
    static let animdudeID = 41
    static let securityID = 50
    static let djMusicManID = 87
    static let foxyEXEID = 89

    var onJumpscare: ((Int) -> Void)?
    var onPowerDrained: (() -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    // MARK: Coffee (40)

    final class CoffeeState {
        var active = false
        var cleared = false
        var activationTime = 0.0
        var frame = 0.0
        var ballX = 96.0
        var ballY = 180.0
        var ballXSpeed = 240.0
        var ballYSpeed = 240.0
        var bunnyY = 180.0
        var bunnySpeed = 0.0
        var rallies = 0
        var minRallies = 2
        var passed = false
    }
    private(set) var coffee = CoffeeState()

    // MARK: Animdude (41)

    final class AnimdudeObstacle {
        var x = 0.0
        var width = 40.0
        var height = 30.0
    }
    final class AnimdudeState {
        var active = false
        var cleared = false
        var activationTime = 0.0
        var playerY = 0.0
        var fallSpeed = 0.0
        var onGround = true
        var obstacles: [AnimdudeObstacle] = []
        var spawnTimer = 1.0
        var elapsed = 0.0
        var lives = 3
        var invuln = 0.0
    }
    private(set) var animdude = AnimdudeState()

    // MARK: Security (50)

    final class SecurityState {
        var active = false
        var battle = false
        var cleared = false
        var playerHP = 1.0
        var enemyHP = 1.0
        var heals = 1
        var actionCooldown = 0.0
        var enemyAttackTimer = 0.0
        var encounterTimer = 0.0
        var deathTimer = 0.0
    }
    private(set) var security = SecurityState()

    // MARK: DJ Music Man (87)

    final class DJMusicManState {
        var active = false
        var cleared = false
        var activationTime = 0.0
        var tracksToComplete = 1
        var tracksCompleted = 0
        var trackTime = 0.0
        var notes: [Double] = []
        var noteInputs: [Bool] = []
        var notePlaceIndex = 0
        var cuePlayed = false
        var winPending = false
        var handFrame = 0
        var handStage = "Lower"
        var slamPlayed = false
        var appearPlayed = false
        var occupied = [false, false, false] // left doorway, window, right doorway
        var yOffset = 32.0
        var ySpeed = 0.0
        var yStretch = 1.0
        var size = 0.5
        var prying = false
        var laserDoor = false
        var laserDoorTimer = 0.0
        var headPos = 0.0
        var headPosSpeed = 0.0
        var leaving = false
        var angleOffsetDirection = 0
        var angleOffset = 180.0
        var angleOffsetSpeed = 0.0
        var angleOffsetTarget = 180.0
        var turn = 0.0
        var turnDir = 0 // -1/0/1
        var success = 0 // -1 fail, 0 neutral, 1 pass/win
        var barOffset = -64.0
        var showBar = true
        var pendingIndex = 0
        var pendingHit = false
        var goodHits = 0
        var missCount = 0
    }
    private(set) var djMusicMan = DJMusicManState()

    // MARK: Foxy.EXE (89)

    final class FoxyFakerState {
        var id = 0
        var rect = CGRect(x: 0, y: 0, width: 80, height: 40)
    }
    final class FoxyEXEState {
        var active = false
        var cleared = false
        var aggro = 0.0
        var spawnTimer = 0.0
        var scareTimer = 0.0
        var anomalies: [FoxyFakerState] = []
        var lastAnomalyID = -1
    }
    private(set) var foxyEXE = FoxyEXEState()

    // MARK: Lifecycle

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
    }

    func update(dt: TimeInterval, hour: Int, timer: Double, pointer: CGPoint) {
        applySchedule(upToHour: hour)
        updateCoffee(dt: dt, timer: timer, pointer: pointer)
        updateAnimdude(dt: dt, timer: timer)
        updateSecurity(dt: dt)
        updateDJMusicMan(dt: dt, timer: timer)
        updateFoxyEXE(dt: dt)
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
    }

    // MARK: Coffee

    private func updateCoffee(dt: TimeInterval, timer: Double, pointer: CGPoint) {
        let ai = state.aiLevels[Self.coffeeID]
        if ai <= 0 { coffee.active = false; coffee.cleared = false; return }
        if !coffee.active {
            if timer >= coffee.activationTime { startCoffee(ai: ai) }
            return
        }
        guard !coffee.cleared else { return }

        let ns = max(1.0, state.nightSpeedup)
        coffee.minRallies = Int(ceil((2.0 + 6.0 * Double(ai) / 20.0) / ns))
        if coffee.frame == 0 {
            coffee.ballXSpeed = (2.0 + (5.0 * Double(ai) / 20.0)) * 60.0
            coffee.ballYSpeed = coffee.ballXSpeed
            coffee.bunnySpeed = 0
        }
        coffee.frame += dt
        let dx = coffee.ballXSpeed * dt
        let dy = coffee.ballYSpeed * dt
        let edgeL: Double = abs(pointer.y - coffee.ballY) > 52 ? -32 : 72
        if coffee.ballX + dx <= edgeL && !coffee.passed {
            coffee.ballX = edgeL
            coffee.ballXSpeed = -coffee.ballXSpeed
            coffee.passed = true
            FBAudio.shared.playSFX("sfxCoffeeBounce", rate: 0.5) // 2.2.3 oCoffee horizontal bounce
        } else if coffee.ballX + dx >= 568 && !coffee.cleared {
            coffee.ballX = 568
            coffee.ballXSpeed = -coffee.ballXSpeed
            coffee.rallies += 1
            FBAudio.shared.playSFX("sfxCoffeeBounce", rate: 0.5)
        } else {
            coffee.ballX += dx
        }
        if coffee.ballY + dy <= 16 {
            coffee.ballY = 16
            coffee.ballYSpeed = -coffee.ballYSpeed
            FBAudio.shared.playSFX("sfxCoffeeBounce", rate: 0.25)
        } else if coffee.ballY + dy >= 344 {
            coffee.ballY = 344
            coffee.ballYSpeed = -coffee.ballYSpeed
            FBAudio.shared.playSFX("sfxCoffeeBounce", rate: 0.25)
        } else {
            coffee.ballY += dy
        }
        if coffee.ballXSpeed > 0 && !coffee.cleared {
            coffee.bunnySpeed += (coffee.ballY - coffee.bunnyY) * 0.5 * 0.1
        } else {
            coffee.bunnySpeed *= 0.8
        }
        coffee.bunnyY += coffee.bunnySpeed * dt

        if abs(coffee.ballX - 320) > 352 {
            coffee.cleared = true
            // 2.2.3 oCoffee_Step_0: warning/fail sounds.
            FBAudio.shared.playSFX("sfxCoffeeWarning")
            if coffee.ballX < 320 {
                FBAudio.shared.playSFX("sfxBitExplosion")
                state.drainPower(100)
                onPowerDrained?()
            }
        }
    }

    private func startCoffee(ai: Int) {
        coffee.active = true
        coffee.cleared = false
        coffee.activationTime = Double.random(in: 5...270)
        coffee.frame = 0
        coffee.ballX = 96
        coffee.ballY = 180
        coffee.ballXSpeed = (2.0 + (5.0 * Double(ai) / 20.0)) * 60.0
        coffee.ballYSpeed = coffee.ballXSpeed
        coffee.bunnyY = 180
        coffee.bunnySpeed = 0
        coffee.rallies = 0
        coffee.minRallies = 2
        coffee.passed = false
    }

    // MARK: Animdude

    private func updateAnimdude(dt: TimeInterval, timer: Double) {
        let ai = state.aiLevels[Self.animdudeID]
        if ai <= 0 {
            if animdude.active { FBAudio.shared.stopSFX("mus_Animdude") }
            animdude.active = false; animdude.cleared = false; animdude.obstacles = []
            return
        }
        if !animdude.active {
            if timer >= animdude.activationTime {
                animdude.active = true; animdude.cleared = false; animdude.elapsed = 0
                animdude.lives = Int(round(1.0 / max(0.05, 1.0 - Double(ai) / 20)))
                // 2.2.3 oAnimdude_Player_Create_0/Step_0: opening/countdown/music cues (simplified).
                FBAudio.shared.playSFX("sfxBitCountdown")
                FBAudio.shared.playLoopedSFX("mus_Animdude")
            }
            return
        }
        guard !animdude.cleared else { return }
        animdude.elapsed += dt
        animdude.invuln = max(0, animdude.invuln - dt)

        animdude.playerY += animdude.fallSpeed * dt
        animdude.fallSpeed -= 1200 * dt
        if animdude.playerY <= 0 { animdude.playerY = 0; animdude.fallSpeed = 0; animdude.onGround = true }

        animdude.spawnTimer -= dt
        if animdude.spawnTimer <= 0 {
            let obstacle = AnimdudeObstacle()
            obstacle.x = 640
            obstacle.width = 40
            obstacle.height = 24 + Double(Int.random(in: 0...40))
            animdude.obstacles.append(obstacle)
            animdude.spawnTimer = 1.0 - 0.2 * (Double(ai) / 20.0) + Double.random(in: 0...0.4)
        }
        let moveSpeed = 150 + 60 * (Double(ai) / 20)
        var survivors: [AnimdudeObstacle] = []
        for obstacle in animdude.obstacles {
            obstacle.x -= moveSpeed * dt
            if obstacle.x + obstacle.width < 55 || obstacle.x > 105 { survivors.append(obstacle); continue }
            let top = 300 - obstacle.height
            if animdude.invuln > 0 { survivors.append(obstacle); continue }
            if top < animdude.playerY + 40 && obstacle.x + obstacle.width > 60 && obstacle.x < 100 {
                animdude.lives -= 1
                animdude.invuln = 1
                animdude.playerY = 80
                animdude.fallSpeed = -300
                animdude.onGround = false
                // 2.2.3 oAnimdude_Player_*: hit/trap cue.
                FBAudio.shared.playSFX("sfxBitThud")
                continue
            }
            survivors.append(obstacle)
        }
        animdude.obstacles = survivors
        if animdude.lives <= 0 {
            animdude.active = false
            animdude.cleared = true
            FBAudio.shared.stopSFX("mus_Animdude")
            // 2.2.3 oAnimdude_Player_*: death cue.
            FBAudio.shared.playSFX("sfxBitPunish")
            onJumpscare?(Self.animdudeID)
            return
        }
        if animdude.elapsed >= 25 {
            animdude.cleared = true; animdude.active = false
            FBAudio.shared.stopSFX("mus_Animdude")
            // 2.2.3 oAnimdude_Player_*: victory cue (simplified).
            FBAudio.shared.playSFX("sfxBitBoost")
        }
    }

    /// Tap on the platformer window to jump the runner. Consumed only while the
    /// minigame owns the pointer.
    @discardableResult
    func animdudeTap(at point: CGPoint) -> Bool {
        guard animdude.active, !animdude.cleared else { return false }
        if point.x > 0 && point.x < 640, point.y > 40, point.y < 250 {
            if animdude.onGround {
                animdude.onGround = false; animdude.fallSpeed = -260
                // 2.2.3 oAnimdude_Player_*: jump cue.
                FBAudio.shared.playSFX("sfxBitJump")
                return true
            }
        }
        return false
    }

    // MARK: Security

    private func updateSecurity(dt: TimeInterval) {
        let ai = state.aiLevels[Self.securityID]
        if ai <= 0 { security.active = false; security.cleared = false; security.battle = false; security.enemyHP = 1; security.heals = 1; security.actionCooldown = 0; security.enemyAttackTimer = 0; security.encounterTimer = 0; security.deathTimer = 0; return }
        security.active = true
        if security.deathTimer > 0 {
            security.deathTimer -= dt
            if security.deathTimer <= 0 {
                security.battle = false
                security.enemyHP = 1
                security.heals = 1
                security.encounterTimer = 60 * (24 - 16 * (Double(ai) / 20))
                onJumpscare?(Self.securityID)
            }
            return
        }
        if !security.battle {
            security.encounterTimer -= dt
            if security.encounterTimer <= 0 {
                security.battle = true
                security.enemyHP = 1
                security.heals = 1
                security.actionCooldown = 0
                security.enemyAttackTimer = (240 - 120 * (Double(ai) / 20)) / 60
            }
            return
        }
        if security.actionCooldown > 0 { security.actionCooldown -= dt }
        if security.actionCooldown <= 0 && security.enemyHP > 0 {
            security.enemyAttackTimer -= dt
            if security.enemyAttackTimer <= 0 {
                security.enemyAttackTimer = (240 - 120 * (Double(ai) / 20)) / 60
                security.playerHP -= 0.25
                // 2.2.3 oSecurity_*: take-damage cue.
                FBAudio.shared.playSFX("sfxBitPunish")
            }
        }
        if security.playerHP <= 0 {
            security.battle = false
            security.enemyHP = 1
            security.heals = 1
            security.deathTimer = 2
            // 2.2.3 oSecurity_*: death cue.
            FBAudio.shared.playSFX("sfxBitExplosionAlt")
            return
        }
    }

    /// FIGHT command. Consumed only while a battle is live and the cooldown is
    /// clear; winning the enemy grants one token.
    @discardableResult
    func securityFight(at point: CGPoint) -> Bool {
        let ai = state.aiLevels[Self.securityID]
        guard security.battle, security.actionCooldown <= 0, security.enemyHP > 0 else { return false }
        security.actionCooldown = 1.0
        security.enemyHP -= 0.5
        // 2.2.3 oSecurity_*: attack cue.
        FBAudio.shared.playSFX("sfxBitCrunch")
        if security.enemyHP <= 0 {
            security.battle = false
            security.heals = 1
            security.enemyHP = 1
            state.tokens += 1
            security.encounterTimer = 60 * (24 - 16 * (Double(ai) / 20))
            // 2.2.3 oSecurity_*: win cue.
            FBAudio.shared.playSFX("sfxBitCollect")
        }
        return true
    }

    /// HEAL command. Consumed only while a battle is live and a heal is left.
    @discardableResult
    func securityHeal(at point: CGPoint) -> Bool {
        let ai = state.aiLevels[Self.securityID]
        guard security.battle, security.actionCooldown <= 0, security.heals > 0 else { return false }
        security.heals -= 1
        security.actionCooldown = (30 + 15 * (Double(ai) / 20)) / 60
        security.playerHP = 1
        security.enemyAttackTimer += 0.5
        // 2.2.3 oSecurity_*: heal cue.
        FBAudio.shared.playSFX("sfxBitBoost")
        return true
    }

    // MARK: DJ Music Man

    /// 2.2.3 oDJMusicMan_Step_0 physical-hands `Occupied` slots:
    /// left doorway, window, right doorway; uses `doorway_available(...,false)` + `window_available`.
    private func reserveDJMusicManPhysicalSlots() -> Bool {
        let id = Self.djMusicManID
        if !djMusicMan.occupied[0],
           !state.doors[0],
           state.doorOccupant.indices.contains(0), state.doorOccupant[0] == -1 {
            djMusicMan.occupied[0] = true
            state.doorOccupant[0] = id
        }
        if !djMusicMan.occupied[1], state.windowOccupant == -1 {
            djMusicMan.occupied[1] = true
            state.windowOccupant = id
        }
        if !djMusicMan.occupied[2],
           !state.doors[1],
           state.doorOccupant.indices.contains(1), state.doorOccupant[1] == -1 {
            djMusicMan.occupied[2] = true
            state.doorOccupant[1] = id
        }
        return !djMusicMan.occupied.contains(false)
    }

    /// 2.2.3 `CleanUp` + `Remove`: clear doorway/window reservations and stop physical-hands audio.
    private func releaseDJMusicManPhysicalSlots() {
        let id = Self.djMusicManID
        if state.doorOccupant.indices.contains(0), state.doorOccupant[0] == id {
            state.doorOccupant[0] = -1
        }
        if state.windowOccupant == id {
            state.windowOccupant = -1
        }
        if state.doorOccupant.indices.contains(1), state.doorOccupant[1] == id {
            state.doorOccupant[1] = -1
        }
        djMusicMan.occupied = [false, false, false]
        djMusicMan.handStage = "Remove"
        djMusicMan.leaving = true // `oDJMusicMan_Head_Alarm_0` on `SOUND_Win`.
    }

    /// `oDJMusicMan_CleanUp_0` + `Remove`: destroy physical hands/head, release slots/audio, reset.
    private func cleanUpDJMusicManPhysicalHands() {
        let id = Self.djMusicManID
        if state.doorOccupant.indices.contains(0), state.doorOccupant[0] == id { state.doorOccupant[0] = -1 }
        if state.doorOccupant.indices.contains(1), state.doorOccupant[1] == id { state.doorOccupant[1] = -1 }
        if state.windowOccupant == id { state.windowOccupant = -1 }
        djMusicMan.occupied = [false, false, false]
        djMusicMan.handStage = "CleanUp"
        djMusicMan.handFrame = 0
        djMusicMan.yOffset = 32
        djMusicMan.ySpeed = 0
        djMusicMan.yStretch = 1
        djMusicMan.size = 0.5
        djMusicMan.prying = false
        djMusicMan.winPending = false
        djMusicMan.active = false
        djMusicMan.cleared = true
        djMusicMan.leaving = false
        djMusicMan.success = 0
        FBAudio.shared.stopSFX("sfxDJMMBeat")
        FBAudio.shared.stopSFX("sfxDJMMBeatEnd")
    }

    /// 2.2.3 `oDJMusicMan_Head_Step_0` `HeadPos` spring + `Leaving`.
    private func updateDJMusicManHeadPos() {
        let targetBias = djMusicMan.leaving ? 0.0 : 1.0
        let speedTarget = (targetBias - djMusicMan.headPos) * (djMusicMan.leaving ? 0.05 : 0.1)
        let speedBlend = djMusicMan.leaving ? 0.05 : 0.2
        djMusicMan.headPos += djMusicMan.headPosSpeed
        djMusicMan.headPosSpeed += (speedTarget - djMusicMan.headPosSpeed) * speedBlend
    }

    /// `AngleOffset*`, `AngleOffsetDirection`, `AngleOffsetTarget`, `Leaving`.
    private func updateDJMusicManHeadAngle() {
        if djMusicMan.headPosSpeed < 1, djMusicMan.angleOffsetTarget == 180 {
            djMusicMan.angleOffsetSpeed = 10
            djMusicMan.angleOffsetTarget = 5
        }
        if djMusicMan.leaving { djMusicMan.angleOffsetTarget = 150 }
        djMusicMan.angleOffset += djMusicMan.angleOffsetSpeed
        let angleSpeedTarget = (djMusicMan.angleOffsetTarget - djMusicMan.angleOffset)
            * (djMusicMan.leaving ? 0.05 : 0.1)
        let angleSpeedBlend = djMusicMan.leaving ? 0.02 : 0.1
        djMusicMan.angleOffsetSpeed += (angleSpeedTarget - djMusicMan.angleOffsetSpeed) * angleSpeedBlend
    }

    /// `Turn`, `TurnDir`, `image_index` source; `SOUND_Left`, `SOUND_Right`, `SOUND_YourTurn`, `SOUND_Cue`.
    private func updateDJMusicManHeadTurn() {
        djMusicMan.turn += (((Double(djMusicMan.turnDir) * -10) - djMusicMan.turn) / 4)
    }

    private func updateDJMusicMan(dt: TimeInterval, timer: Double) {
        let ai = state.aiLevels[Self.djMusicManID]
        if ai <= 0 {
            djMusicMan.active = false; djMusicMan.cleared = false
            cleanUpDJMusicManPhysicalHands()
            return
        }
        if djMusicMan.laserDoor { djMusicMan.laserDoorTimer += 1 }
        // `oDJMusicMan_RhythmBar_Draw_77`: `BarOffset` eases to `ShowBar ? 0 : -64`.
        let barOffsetTarget = djMusicMan.showBar ? 0.0 : -64.0
        djMusicMan.barOffset += ((barOffsetTarget - djMusicMan.barOffset) / 5)
        if djMusicMan.active || djMusicMan.winPending || djMusicMan.handStage == "Remove" {
            if djMusicMan.active {
                updateDJMusicManHeadPos()
                updateDJMusicManHeadAngle()
                updateDJMusicManHeadTurn()
            }
            // 2.2.3 oDJMusicMan_Step_0 physical-hands motion + `Lower` Frame>=30 sound trigger.
            if djMusicMan.handStage == "Lower" || djMusicMan.handStage == "Upward" {
            djMusicMan.yOffset += (150 - djMusicMan.yOffset) / 12
            djMusicMan.size += (1 - djMusicMan.size) / 12
        }
        if djMusicMan.handStage == "Lower" {
            djMusicMan.handFrame += 1
            if djMusicMan.handFrame >= 30 {
                // `reverb_sound(choose_from_array(SOUND_Appear),0,500,false,2)`.
                let appearSounds = [
                    "voc_DJMusicMan_Appear1",
                    "voc_DJMusicMan_Appear2",
                    "voc_DJMusicMan_Appear3",
                    "voc_DJMusicMan_Appear4"
                ]
                FBAudio.shared.playSFXReverb(
                    appearSounds.randomElement() ?? "voc_DJMusicMan_Appear1",
                    reverbSize: 1.0,
                    reverbMix: 0.2,
                    reverbGain: 2.0
                )
                // `reverb_sound(SOUND_Slam,0,0,false,3,0.5,0.5)`.
                FBAudio.shared.playSFXReverb(
                    "sfxMetalSlam",
                    reverbSize: 0.5,
                    reverbMix: 0.5,
                    reverbGain: 3.0
                )
                // `simple_sound(SOUND_Creak,0,0,false,0.7,20,0.5)`.
                FBAudio.shared.playSFX("sfxEndoCreak", rate: 0.5, volume: 0.7)
                djMusicMan.handFrame = 0
                djMusicMan.handStage = "Upward"
                djMusicMan.slamPlayed = true
                djMusicMan.appearPlayed = true
            }
        }
        if djMusicMan.handStage == "Upward" {
            djMusicMan.ySpeed -= 5
            djMusicMan.yOffset += djMusicMan.ySpeed
            djMusicMan.yStretch = 1 + (abs(djMusicMan.ySpeed) - 1) * 0.02
            if djMusicMan.yOffset < 0 {
                djMusicMan.handFrame = 0
                djMusicMan.handStage = "Settle"
                djMusicMan.yStretch = 0.9
                djMusicMan.yOffset = 0
            }
        } else if djMusicMan.handStage == "Settle" {
            // 2.2.3 oDJMusicMan_Step_0 `Settle` -> `Attacking`, `Prying`.
            djMusicMan.yOffset += (0 - djMusicMan.yOffset) / 5
            djMusicMan.yStretch += (1 - djMusicMan.yStretch) / 5
            djMusicMan.prying = true
            if Int(djMusicMan.yOffset.rounded()) == 0 {
                djMusicMan.yOffset = 0
                djMusicMan.handStage = "Attacking"
                djMusicMan.handFrame = 0
            }
        }
        if djMusicMan.handStage == "Attacking" {
            // `KillTime` is declared but unused in 2.2.3 `oDJMusicMan_Step_0`; `Prying` drives `YOffset`.
            if djMusicMan.laserDoor {
                djMusicMan.yOffset = 201
            }
            djMusicMan.yStretch += (1 - djMusicMan.yStretch) / 5
            if djMusicMan.prying {
                djMusicMan.yOffset = max(djMusicMan.yOffset + (djMusicMan.ySpeed - 1), 0)
                djMusicMan.ySpeed *= 0.75
            }
        } else if djMusicMan.handStage == "Remove" {
            // `Remove`: `Prying=false`, `YOffset += YSpeed`, `YSpeed += -1.25`, `Size -= Size/50`.
            djMusicMan.prying = false
            djMusicMan.yOffset += djMusicMan.ySpeed
            djMusicMan.ySpeed += -1.25
            djMusicMan.size -= djMusicMan.size / 50
            djMusicMan.handFrame = 0
            // `oDJMusicMan_RhythmBar_Step_1` `Completed`, `SOUND_BeatEnd`, `BarOffset`, `CleanUp`.
            if Int(djMusicMan.barOffset.rounded()) == -64,
               !FBAudio.shared.isSFXPlaying("sfxDJMMBeatEnd") {
                cleanUpDJMusicManPhysicalHands()
            }
        }
        let physicalDoorBlocking = djMusicMan.handStage == "Lower"
            || djMusicMan.handStage == "Upward"
            || djMusicMan.handStage == "Settle"
        if physicalDoorBlocking {
            // `global.Tools.Doors[0/1] = 1/30` in `Lower`, `Upward`, `Settle`.
            if state.doorToolsDisabled.indices.contains(0) {
                state.doorToolsDisabled[0] = max(state.doorToolsDisabled[0], 1.0 / 30.0)
            }
            if state.doorToolsDisabled.indices.contains(1) {
                state.doorToolsDisabled[1] = max(state.doorToolsDisabled[1], 1.0 / 30.0)
            }
        }
        if djMusicMan.prying {
            // `oDoor_Step_0`: any DJMM `Prying` forces both doors open; `YOffset` drives door travel.
            if state.doors.indices.contains(0) { state.doors[0] = false }
            if state.doors.indices.contains(1) { state.doors[1] = false }
        }
        }
        // 2.2.3 oDJMusicMan_RhythmBar_Step_1: SOUND_BeatEnd -> SOUND_Win (simplified staging).
        if djMusicMan.winPending, !FBAudio.shared.isSFXPlaying("sfxDJMMBeatEnd") {
            djMusicMan.winPending = false
            // `reverb_sound(choose_from_array(SOUND_Win),0,500,false,2,0.5,0.25)`.
            let winSounds = [
                "voc_DJMusicMan_Win1",
                "voc_DJMusicMan_Win2",
                "voc_DJMusicMan_Win3",
                "voc_DJMusicMan_Win4",
                "voc_DJMusicMan_Win5",
                "voc_DJMusicMan_Win6"
            ]
            FBAudio.shared.playSFXReverb(
                winSounds.randomElement() ?? "voc_DJMusicMan_Win1",
                reverbSize: 0.5,
                reverbMix: 0.25,
                reverbGain: 2.0
            )
            djMusicMan.handStage = "Remove"
            djMusicMan.showBar = false // `SOUND_Win` sets `ShowBar=false`.
            FBAudio.shared.stopSFX("sfxDJMMBeatEnd")
            FBAudio.shared.stopSFX("sfxDJMMBeat")
            releaseDJMusicManPhysicalSlots()
        }
        if !djMusicMan.active {
            if !djMusicMan.cleared, timer >= djMusicMan.activationTime, reserveDJMusicManPhysicalSlots() {
                djMusicMan.active = true
                djMusicMan.cleared = false
                djMusicMan.tracksToComplete = Int((6.0 / ((max(1.0, state.nightSpeedup) + 3.0) / 2.0)).rounded())
                djMusicMan.tracksCompleted = 0
                djMusicMan.trackTime = 0
                djMusicMan.notes = [0.75, 1.5, 2.25, 3.0, 3.75, 4.5]
                djMusicMan.noteInputs = djMusicMan.notes.map { _ in Bool.random() }
                djMusicMan.notePlaceIndex = 0
                djMusicMan.cuePlayed = false
                djMusicMan.winPending = false
                djMusicMan.handFrame = 0
                djMusicMan.handStage = "Lower"
                djMusicMan.slamPlayed = false
                djMusicMan.appearPlayed = false
                djMusicMan.yOffset = 32
                djMusicMan.ySpeed = 0
                djMusicMan.yStretch = 1
                djMusicMan.size = 0.5
                djMusicMan.prying = false
                djMusicMan.leaving = false
                djMusicMan.success = 0
                djMusicMan.barOffset = -64
                djMusicMan.showBar = true
                djMusicMan.pendingIndex = 0
                djMusicMan.pendingHit = false
                djMusicMan.goodHits = 0
                djMusicMan.missCount = 0
                // 2.2.3 oDJMusicMan_Step_0 `SOUND_Creak`: pitch .75; GML gain 2, FBAudio clamps output volume.
                FBAudio.shared.playSFX("sfxEndoCreak", rate: 0.75, volume: 1.0)
                // 2.2.3 oDJMusicMan_RhythmBar_Alarm_0/Step_1: backing beat loop (simplified).
                FBAudio.shared.playLoopedSFX("sfxDJMMBeat")
            }
            return
        }
        guard !djMusicMan.cleared else { return }
        djMusicMan.trackTime += dt
        // 2.2.3 oDJMusicMan_RhythmBar_Step_1: SOUND_Cue before note placement (simplified).
        if !djMusicMan.cuePlayed {
            let firstNote = djMusicMan.notes.first ?? 0
            if djMusicMan.trackTime >= max(0, firstNote - 0.5) {
                djMusicMan.turnDir = 0
                djMusicMan.success = 0
                FBAudio.shared.playSFX("sfxBitCollect")
                djMusicMan.turnDir = 0
                let yourTurnSounds = [
                    "voc_DJMusicMan_YourTurn1",
                    "voc_DJMusicMan_YourTurn2",
                    "voc_DJMusicMan_YourTurn3"
                ]
                // `reverb_sound(choose_from_array(SOUND_YourTurn),0,500,false,2,0.5,0.25)`.
                FBAudio.shared.playSFXReverb(
                    yourTurnSounds.randomElement() ?? "voc_DJMusicMan_YourTurn1",
                    reverbSize: 0.5,
                    reverbMix: 0.25,
                    reverbGain: 2.0
                )
                djMusicMan.cuePlayed = true
            }
        }
        // 2.2.3 oDJMusicMan_RhythmBar_Step_1: note placement cue + pitch.
        if djMusicMan.notePlaceIndex < djMusicMan.notes.count,
           djMusicMan.trackTime >= djMusicMan.notes[djMusicMan.notePlaceIndex] {
            let noteInput = djMusicMan.noteInputs.indices.contains(djMusicMan.notePlaceIndex)
                ? djMusicMan.noteInputs[djMusicMan.notePlaceIndex] : false
            FBAudio.shared.playSFX("sfxDoofas_Pop", rate: noteInput ? 1.2 : 0.8)
            let leftSounds = [
                "voc_DJMusicMan_Left1",
                "voc_DJMusicMan_Left2",
                "voc_DJMusicMan_Left3"
            ]
            let rightSounds = [
                "voc_DJMusicMan_Right1",
                "voc_DJMusicMan_Right2",
                "voc_DJMusicMan_Right3"
            ]
            let directionSounds = noteInput ? rightSounds : leftSounds
            djMusicMan.turn = 0
            djMusicMan.turnDir = noteInput ? 1 : -1
            // `reverb_sound(choose_from_array(Inputs ? SOUND_Right : SOUND_Left),0,500,false,2,0.5,0.25)`.
            FBAudio.shared.playSFXReverb(
                directionSounds.randomElement() ?? (noteInput ? "voc_DJMusicMan_Right1" : "voc_DJMusicMan_Left1"),
                reverbSize: 0.5,
                reverbMix: 0.25,
                reverbGain: 2.0
            )
            djMusicMan.notePlaceIndex += 1
        }
        if djMusicMan.pendingIndex < djMusicMan.notes.count, djMusicMan.pendingHit {
            djMusicMan.pendingHit = false
            djMusicMan.pendingIndex += 1
            djMusicMan.goodHits += 1
        }
        if djMusicMan.pendingIndex < djMusicMan.notes.count, djMusicMan.trackTime >= djMusicMan.notes[djMusicMan.pendingIndex] {
            if !djMusicMan.pendingHit { djMusicMan.goodHits = max(0, djMusicMan.goodHits - 1) }
        }
        if djMusicMan.pendingIndex >= djMusicMan.notes.count {
            let score = max(0, 100 - 25 * Double(djMusicMan.notes.count - djMusicMan.goodHits))
            if score >= 50 {
                state.tokens += 1
                // 2.2.3 oDJMusicMan_*: pass cue.
                FBAudio.shared.playSFX("sfxBitCollect")
                djMusicMan.success = 1
                djMusicMan.tracksCompleted += 1
                if djMusicMan.tracksCompleted >= djMusicMan.tracksToComplete {
                    djMusicMan.cleared = true
                    djMusicMan.active = false
                    FBAudio.shared.stopSFX("sfxDJMMBeat")
                    FBAudio.shared.playSFX("sfxDJMMBeatEnd", volume: 0.5)
                    djMusicMan.winPending = true
                    return
                }
                djMusicMan.trackTime = 0
                djMusicMan.noteInputs = djMusicMan.notes.map { _ in Bool.random() }
                djMusicMan.notePlaceIndex = 0
                djMusicMan.cuePlayed = false
                djMusicMan.pendingIndex = 0
                djMusicMan.pendingHit = false
                djMusicMan.goodHits = 0
            } else {
                djMusicMan.missCount += 1
                // 2.2.3 oDJMusicMan_*: fail cue.
                FBAudio.shared.playSFX("sfxBitPunish")
                djMusicMan.success = -1
                if djMusicMan.missCount > djMusicMan.tracksToComplete / 2 {
                    djMusicMan.cleared = true
                    djMusicMan.active = false
                    FBAudio.shared.stopSFX("sfxDJMMBeat")
                    FBAudio.shared.playSFX("sfxDJMMBeatEnd", volume: 0.5)
                    releaseDJMusicManPhysicalSlots()
                    onJumpscare?(Self.djMusicManID)
                }
            }
        }
    }

    /// Native `oLaserDoor` bridge. When true, `Attacking` pins `YOffset` to 201.
    func setDJMusicManLaserDoor(_ active: Bool) {
        djMusicMan.laserDoor = active
        if active { djMusicMan.laserDoorTimer = 0 }
    }

    /// Tap a door button while a rhythm note is pending. Simplified: any tap on
    /// a live pending note counts as a good hit.
    @discardableResult
    func djMusicManTap(at point: CGPoint) -> Bool {
        guard djMusicMan.active, !djMusicMan.cleared else { return false }
        guard djMusicMan.pendingIndex < djMusicMan.notes.count else { return false }
        djMusicMan.pendingHit = true
        // 2.2.3 oDJMusicMan_RhythmBar_Step_1: note input cue + pitch.
        FBAudio.shared.playSFX("sfxTaunt", rate: 1.2)
        return true
    }

    // MARK: Foxy.EXE

    private func updateFoxyEXE(dt: TimeInterval) {
        let ai = state.aiLevels[Self.foxyEXEID]
        if ai <= 0 {
            if foxyEXE.active || !foxyEXE.anomalies.isEmpty {
                FBAudio.shared.stopSFX("sfxFoxyEXECountdown")
                FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static")
            }
            foxyEXE.active = false; foxyEXE.cleared = false; foxyEXE.anomalies = []; foxyEXE.spawnTimer = 0; foxyEXE.aggro = 0
            return
        }
        if foxyEXE.cleared {
            FBAudio.shared.stopSFX("sfxFoxyEXECountdown")
            FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static")
            return
        }
        // 2.2.3 oFoxyEXE_Step_0: always active when AI>0; spawn anomalies over time.
        foxyEXE.active = true
        foxyEXE.spawnTimer += dt
        let timeToSpawn = 35 - 23 * (Double(ai) / 20)
        while foxyEXE.spawnTimer >= timeToSpawn, foxyEXE.anomalies.count < 4 {
            foxyEXE.spawnTimer -= timeToSpawn
            spawnFoxyAnomaly()
        }
        if foxyEXE.anomalies.count >= 3 {
            // 2.2.3 oFoxyEXE_Step_0: countdown/static pressure (simplified no gain ramp).
            FBAudio.shared.playLoopedSFX("sfxFoxyEXECountdown")
            FBAudio.shared.playLoopedSFX("sfxIgnitedFreddy_Static")
            foxyEXE.aggro += dt / 6.0
            if foxyEXE.aggro >= 1 {
                foxyEXE.cleared = true
                foxyEXE.active = false
                FBAudio.shared.stopSFX("sfxFoxyEXECountdown")
                FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static")
                onJumpscare?(Self.foxyEXEID)
            }
        } else {
            foxyEXE.aggro = max(0, foxyEXE.aggro - dt)
            FBAudio.shared.stopSFX("sfxFoxyEXECountdown")
            FBAudio.shared.stopSFX("sfxIgnitedFreddy_Static")
        }
        if foxyEXE.scareTimer > 0 { foxyEXE.scareTimer -= dt }
    }

    private func spawnFoxyAnomaly() {
        let candidates = [0, 1, 2, 3]
        var chosen = candidates.randomElement() ?? 0
        if chosen == foxyEXE.lastAnomalyID { chosen = (chosen + 1) % 4 }
        foxyEXE.lastAnomalyID = chosen
        let faker = FoxyFakerState()
        faker.id = chosen
        faker.rect = foxyAnomalyRect(for: chosen)
        foxyEXE.anomalies.append(faker)
        // 2.2.3 oFoxyEXE_Create_0: glitch + laugh on spawn (kitty mode omitted).
        FBAudio.shared.playSFX("sfxMalhareBlip")
        FBAudio.shared.playSFX("voc_FoxyEXE_Laugh")
    }

    private func foxyAnomalyRect(for id: Int) -> CGRect {
        switch id {
        case 0: return CGRect(x: 250, y: 60, width: 80, height: 40)
        case 1: return CGRect(x: 40, y: 60, width: 80, height: 40)
        case 2: return CGRect(x: 300, y: 250, width: 80, height: 40)
        default: return CGRect(x: 420, y: 250, width: 80, height: 40)
        }
    }

    /// Click a live fake anomaly to destroy it and drop aggro.
    /// 2.2.3 oFoxyEXE_Create_0 destroy_faker(): destroy fakers, play glitch+laugh, reset aggro, stun timer (simplified).
    @discardableResult
    func foxyEXEHandleTap(at point: CGPoint) -> Bool {
        guard foxyEXE.active, !foxyEXE.cleared else { return false }
        let hit = foxyEXE.anomalies.first { $0.rect.contains(point) }
        guard let hit else { return false }
        let stunBonus = 2 - foxyEXE.anomalies.count
        foxyEXE.spawnTimer -= Double(stunBonus * 8)
        foxyEXE.anomalies.removeAll()
        foxyEXE.aggro = 0
        foxyEXE.scareTimer = 1
        FBAudio.shared.playSFX("sfxMalhareBlip")
        FBAudio.shared.playSFX("voc_FoxyEXE_Laugh")
        return true
    }

    /// Office pointer routing for the custom-night minigame overlays. Only the
    /// live minigame consumes the pointer; everything else falls through.
    func handleTap(at point: CGPoint) -> Bool {
        if security.battle, security.actionCooldown <= 0 {
            let fightRect = CGRect(x: 282, y: 322, width: 40, height: 14)
            let healRect = CGRect(x: 322, y: 322, width: 40, height: 14)
            if fightRect.contains(point) { if securityFight(at: point) { return true } }
            if healRect.contains(point) { if securityHeal(at: point) { return true } }
        }
        if djMusicMan.active, !djMusicMan.cleared, djMusicMan.pendingIndex < djMusicMan.notes.count {
            if djMusicManTap(at: point) { return true }
        }
        if foxyEXE.active, !foxyEXE.cleared {
            if foxyEXEHandleTap(at: point) { return true }
        }
        if animdude.active, !animdude.cleared {
            if animdudeTap(at: point) { return true }
        }
        return false
    }
}
