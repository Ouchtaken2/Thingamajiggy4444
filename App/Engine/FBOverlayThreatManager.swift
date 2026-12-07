import Foundation
import CoreGraphics

/// Ports small screen-overlay threats from 2.2.3 export:
/// Freddy Frostbear (65), White Tiger (77), Doofas (79), Endoplush (90).
final class FBOverlayThreatManager {
    static let frostbearID = 65
    static let whiteTigerID = 77
    static let doofasID = 79
    static let endoplushID = 90

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var isCustomNight = false
    private var appliedHour = -1

    // MARK: Freddy Frostbear (65) - oFreddyFrostbear_* (wind/snow overlay)
    struct FrostbearSnowflake {
        var x: Double
        var y: Double
        var dir: Double
        var speed: Double
        var angle: Double
    }
    struct Frostbear {
        var frame: Double = 999
        var waitTime: Double = 0
        var direction: Double = 270
        var pushSpeed: Double = 0
        var snowflakeFrame: Double = 0.2
        var snowflakes: [FrostbearSnowflake] = []
        var windPlaying = false
    }
    private(set) var frostbear = Frostbear()
    private(set) var frostbearWindDelta: CGPoint = .zero

    // MARK: White Tiger (77) - oWhiteTiger_* (visual avoidance overlay)
    struct WhiteTiger {
        var frame: Double = 0
        var headOffset: Double = 0
        var headOffsetSpeed: Double = 0
        var headTarget: Double = 0
        var limbOffset: Double = 0
        var limbOffsetSpeed: Double = 0
        var limbTarget: Double = 0
        var active: Int = 0 // 0 idle, 1 shown, -1 leaving
        var randomRange: Double = Double.random(in: 0...1)
        var alarm: Double = 0
    }
    private(set) var whiteTiger = WhiteTiger()

    // MARK: Doofas (79) - oDoofas_*
    struct DoofasPickup {
        var x: Double; var y: Double
        var size: Double = 0
        var timer: Double
        var isCoin: Bool
        var image: Int
    }
    struct Doofas {
        var x: Double = 320
        var y: Double = 180
        var dir: Int = 1
        var blinkFrame: Int = 120
        var walkFrame: Double = 0
        var popsicleTimer: Double = 0
        var popsiclesToSummon: Int = 0
        var pickups: [DoofasPickup] = []
    }
    private(set) var doofas = Doofas()

    // MARK: Endoplush (90) - oEndoplush_*
    struct Endoplush {
        var x: Double = -96
        var y: Double = -96
        var speedX: Double = 0
        var speedY: Double = 0
        var walkFrame: Double = 0
        var drainTimer: Double = 0
        var downtime: Double = 0
        var running = false
        var speedScaler: Double = 0
    }
    private(set) var endoplush = Endoplush()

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
        frostbear = Frostbear()
        frostbearWindDelta = .zero
        FBAudio.shared.stopSFX("sfxFrostbearWind")
        whiteTiger = WhiteTiger()
        doofas = Doofas()
        endoplush = Endoplush()
        let ai = state.aiLevels[Self.frostbearID]
        if ai > 0 { frostbear.waitTime = (30.0 - 15.0 * Double(ai) / 20.0) * Double.random(in: 0.9...1.1) }
    }

    @discardableResult
    func update(dt: TimeInterval, hour: Int, pointer: CGPoint) -> CGPoint {
        applySchedule(upToHour: hour)
        frostbearWindDelta = .zero
        updateFrostbear(dt: dt)
        updateWhiteTiger(dt: dt)
        updateDoofas(dt: dt, pointer: pointer)
        updateEndoplush(dt: dt, pointer: pointer)
        return frostbearWindDelta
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

    // MARK: Freddy Frostbear
    private func updateFrostbear(dt: TimeInterval) {
        let ai = state.aiLevels[Self.frostbearID]
        let step = dt * 60.0
        let speed = 1.5 + 0.5 * Double(ai) / 20.0
        let stormDuration = Double(Int(180.0 + 180.0 * Double(ai) / 20.0))

        if ai <= 0 {
            frostbear.pushSpeed *= pow(0.95, step)
            frostbear.frame += step
            updateFrostbearSnowflakes(step: step)
            if frostbear.windPlaying { FBAudio.shared.stopSFX("sfxFrostbearWind"); frostbear.windPlaying = false }
            return
        }
        if frostbear.frame == 999 && frostbear.waitTime == 0 {
            frostbear.waitTime = (30.0 - 15.0 * Double(ai) / 20.0) * Double.random(in: 0.9...1.1)
        }
        if frostbear.waitTime <= 0 {
            frostbear.frame = -30
            frostbear.waitTime = (30.0 - 15.0 * Double(ai) / 20.0) * Double.random(in: 0.9...1.1)
            frostbear.direction = fmod(frostbear.direction + 90.0, 360.0)
            // 2.2.3 oFreddyFrostbear_Step_0: wind start (simplified, no gain ramp/pitch).
            FBAudio.shared.playLoopedSFX("sfxFrostbearWind")
            frostbear.windPlaying = true
        } else if frostbear.frame >= stormDuration {
            frostbear.waitTime -= dt
        }

        if frostbear.frame >= -30 {
            if frostbear.frame < stormDuration && frostbear.frame > 0 {
                frostbear.pushSpeed += (speed - frostbear.pushSpeed) / 20.0 * step
                state.temperature -= dt
            } else {
                frostbear.pushSpeed *= pow(0.95, step)
            }

            let rad = frostbear.direction * .pi / 180.0
            let dx = cos(rad) * frostbear.pushSpeed * step
            let dy = -sin(rad) * frostbear.pushSpeed * step
            frostbearWindDelta = CGPoint(x: dx, y: dy)

            if frostbear.snowflakeFrame <= 0 {
                let snowSpeed = speed * 640.0 / 360.0
                var sx = 0.0, sy = 0.0
                switch Int(frostbear.direction) % 360 {
                case 0: sx = -16; sy = Double.random(in: 0...360)
                case 90: sx = Double.random(in: 0...640); sy = 376
                case 180: sx = 656; sy = Double.random(in: 0...360)
                default: sx = Double.random(in: 0...640); sy = -16
                }
                frostbear.snowflakes.append(FrostbearSnowflake(
                    x: sx, y: sy, dir: frostbear.direction,
                    speed: snowSpeed * Double.random(in: 1...2), angle: Double.random(in: 0...360)))
                frostbear.snowflakeFrame += 0.2
            }
            if frostbear.frame < stormDuration {
                frostbear.snowflakeFrame -= speed / 60.0 * step
            }
            // 2.2.3 oFreddyFrostbear_Step_0: stop wind after storm (simplified, no fade).
            if frostbear.frame >= stormDuration && frostbear.windPlaying {
                FBAudio.shared.stopSFX("sfxFrostbearWind")
                frostbear.windPlaying = false
            }
        }

        frostbear.frame += step

        updateFrostbearSnowflakes(step: step)
    }

    private func updateFrostbearSnowflakes(step: Double) {
        for i in frostbear.snowflakes.indices.reversed() {
            let rad = frostbear.snowflakes[i].dir * .pi / 180.0
            frostbear.snowflakes[i].x += cos(rad) * frostbear.snowflakes[i].speed * step
            frostbear.snowflakes[i].y -= sin(rad) * frostbear.snowflakes[i].speed * step
            frostbear.snowflakes[i].angle += frostbear.snowflakes[i].speed * step
            let s = frostbear.snowflakes[i]
            if s.x > 656 || s.x < -16 || s.y > 376 || s.y < -16 {
                frostbear.snowflakes.remove(at: i)
            }
        }
        if frostbear.snowflakes.count > 120 {
            frostbear.snowflakes.removeFirst(frostbear.snowflakes.count - 120)
        }
    }

    var frostbearVisible: Bool { state.aiLevels[Self.frostbearID] > 0 && (frostbear.frame >= -30 || !frostbear.snowflakes.isEmpty) }
    var frostbearSnowflakes: [FrostbearSnowflake] { frostbear.snowflakes }

    // MARK: White Tiger
    private func updateWhiteTiger(dt: TimeInterval) {
        let ai = state.aiLevels[Self.whiteTigerID]
        let step = dt * 60.0
        let timeToLeave = (60.0 - 0.0 + (120.0 * Double(ai) / 20.0)) / max(1.0, 1.0 + (state.nightSpeedup - 1.0) * 0.5)
        let nightLen = 360.0 - (360.0 / max(1.0, state.nightSpeedup))
        let timeToAppear = nightLen * 0.2 + (350.0 - timeToLeave - nightLen * 0.2) * whiteTiger.randomRange
        let t = state.progress
        if t >= timeToAppear && t < (timeToAppear + timeToLeave) && whiteTiger.active == 0 && ai > 0 {
            whiteTiger.headTarget = 1
            whiteTiger.alarm = 60
            whiteTiger.active = 1
        }
        if t >= (timeToAppear + timeToLeave) && whiteTiger.active == 1 {
            whiteTiger.headTarget = 0
            whiteTiger.alarm = 15
            whiteTiger.active = -1
        }
        if whiteTiger.alarm > 0 {
            whiteTiger.alarm -= step
            if whiteTiger.alarm <= 0 {
                if whiteTiger.active == 1 { whiteTiger.limbTarget = 1 }
                if whiteTiger.active == -1 { whiteTiger.limbTarget = 0 }
            }
        }
        whiteTiger.frame += step
        whiteTiger.headOffset += whiteTiger.headOffsetSpeed * step
        whiteTiger.headOffsetSpeed += ((whiteTiger.headTarget - whiteTiger.headOffset) * 0.25 - whiteTiger.headOffsetSpeed) * 0.25 * step
        whiteTiger.limbOffset += whiteTiger.limbOffsetSpeed * step
        whiteTiger.limbOffsetSpeed += ((whiteTiger.limbTarget - whiteTiger.limbOffset) * 0.25 - whiteTiger.limbOffsetSpeed) * 0.25 * step
    }

    var whiteTigerVisible: Bool { state.aiLevels[Self.whiteTigerID] > 0 && whiteTiger.active != 0 }

    // MARK: Doofas
    private func updateDoofas(dt: TimeInterval, pointer: CGPoint) {
        let ai = state.aiLevels[Self.doofasID]
        guard ai > 0 else { doofas.pickups.removeAll(); return }
        let px = Double(pointer.x), py = Double(pointer.y)
        let moveX = px - doofas.x
        let moveY = py - doofas.y
        doofas.x += moveX / 2
        doofas.y += moveY / 2
        let moveDiff = sqrt(moveX*moveX + moveY*moveY)
        doofas.walkFrame += moveDiff
        if abs(moveX) >= 0.5 { doofas.dir = moveX >= 0 ? 1 : -1 }

        let maxPopsicleTimer = Double(Int(540.0 - 180.0 * Double(ai) / 20.0))
        if doofas.popsicleTimer <= 0 && state.power > 0 {
            if doofas.popsiclesToSummon > 0 {
                let isCoin = Int.random(in: 0...4) == 3
                let p = DoofasPickup(
                    x: Double.random(in: 20...620), y: Double.random(in: 20...340),
                    timer: isCoin ? 180 : Double(Int(360.0 - 120.0 * Double(ai) / 20.0)),
                    isCoin: isCoin, image: Int.random(in: 0...3))
                doofas.pickups.append(p)
                doofas.popsiclesToSummon -= 1
                // 2.2.3 oDoofas_Step_0: appear/pop sound.
                FBAudio.shared.playSFX("sfxDoofas_Pop")
            }
            if doofas.popsiclesToSummon == 0 {
                doofas.popsicleTimer = maxPopsicleTimer * Double.random(in: 0.8...1.2)
                let base = 1.0 + 2.0 * Double(ai) / 20.0
                doofas.popsiclesToSummon = max(1, Int(round(base + Double.random(in: -0.8...0.8))))
            } else {
                doofas.popsicleTimer = Double(Int.random(in: 5...15))
            }
        }
        doofas.blinkFrame -= 1
        if doofas.blinkFrame <= -5 { doofas.blinkFrame = Int.random(in: 5...60) }
        doofas.popsicleTimer -= dt * 60

        for i in doofas.pickups.indices.reversed() {
            doofas.pickups[i].size += (1 - doofas.pickups[i].size) / 5.0
            doofas.pickups[i].timer -= dt * 60 * (doofas.pickups[i].isCoin ? 2 : 1)
            let dx = doofas.pickups[i].x - doofas.x
            let dy = doofas.pickups[i].y - doofas.y
            if sqrt(dx*dx + dy*dy) < 24 {
                if doofas.pickups[i].isCoin { state.tokens += 1 }
                // 2.2.3 oDoofas_*: collect cue.
                FBAudio.shared.playSFX("sfxDoofas_Collect")
                doofas.pickups.remove(at: i)
                continue
            }
            if doofas.pickups[i].timer <= 0 {
                if !doofas.pickups[i].isCoin {
                    state.drainPower(5)
                    // 2.2.3 oDoofas_*: missed/fail cue.
                    FBAudio.shared.playSFX("sfxBitPunish")
                }
                doofas.pickups.remove(at: i)
            }
        }
    }

    // MARK: Endoplush
    private func updateEndoplush(dt: TimeInterval, pointer: CGPoint) {
        let ai = state.aiLevels[Self.endoplushID]
        guard ai > 0 else { return }
        let diffScaler = Double(ai) / 20.0
        let burnoutTime = 300.0 + 300.0 * diffScaler
        let burnoutDuration = 180.0 - 90.0 * diffScaler
        let step = dt * 60.0
        let traction = 0.99 - 0.02 * pow(diffScaler * 0.8, 1.25)
        let speed = (0.015 + 0.125 * pow(diffScaler * 0.8, 1.4)) * endoplush.speedScaler
        endoplush.speedX *= traction
        endoplush.speedY *= traction
        let tx = Double(pointer.x), ty = Double(pointer.y)
        var dir = atan2(ty - endoplush.y, tx - endoplush.x)
        if !endoplush.running { dir = atan2(endoplush.speedY, endoplush.speedX) }
        endoplush.speedX += cos(dir) * speed * step
        endoplush.speedY += sin(dir) * speed * step
        let prevX = endoplush.x, prevY = endoplush.y
        endoplush.x += endoplush.speedX * step
        endoplush.y += endoplush.speedY * step
        endoplush.walkFrame += sqrt(pow(endoplush.x-prevX,2)+pow(endoplush.y-prevY,2)) / 16.0

        let contact = sqrt(pow(endoplush.x-tx,2)+pow(endoplush.y-ty,2)) <= 18
        var draining = false
        if contact && endoplush.drainTimer <= 0 {
            endoplush.drainTimer = Double(Int(20.0 - 10.0 * diffScaler))
            state.drainPower(max(0.01, state.nightSpeedup / 3.0))
            // 2.2.3 oEndoplush_Step_0: drain cue (zapped voicelines omitted).
            FBAudio.shared.playSFX("sfxBitPunish")
        } else if endoplush.drainTimer > 0 {
            endoplush.drainTimer -= step
            draining = true
        }
        if contact { draining = true }
        if draining {
            endoplush.speedX *= 0.5
            endoplush.speedY *= 0.5
            endoplush.downtime = burnoutTime
        }
        endoplush.speedScaler += ((endoplush.running ? 1 : 0) - endoplush.speedScaler) / (endoplush.running ? 5 : 20)
        if endoplush.downtime > 0 { endoplush.running = true }
        if endoplush.downtime > burnoutTime && (sqrt(pow(endoplush.x-tx,2)+pow(endoplush.y-ty,2)) < 64 || draining) {
            endoplush.running = false
            endoplush.downtime = -burnoutDuration
        }
        endoplush.downtime += step
    }

    var doofasVisible: Bool { state.aiLevels[Self.doofasID] > 0 }
    var endoplushVisible: Bool { state.aiLevels[Self.endoplushID] > 0 }
}
