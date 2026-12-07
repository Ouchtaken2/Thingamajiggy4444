import UIKit

/// Native Midnight Motorist minigame ported from 2.2.3 GML
/// `oMinigame_MidnightMotorist_Create/Draw/Destroy.gml`, `oMM_Car_*`.
/// Semantics: steer/follow pointer, left hold brakes, right hold accelerates,
/// lap scoring with combo, speed/combo reset on crash, top/bottom lane spawners.
/// Simplified: sMM sprites not in curated manifest (placeholder shapes/colors),
/// motor sound loop/pitch via FBAudio extension (best effort), moon/trophy hooks
/// not ported.
final class MidnightMotoristScene: FBScene {
    let title = "Midnight Motorist"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 160, height: 144)

    private struct Car {
        var x: CGFloat
        var y: CGFloat
        var angle: CGFloat
        var speed: CGFloat
    }

    private var initializeRunFlag = true
    private var paused = true
    private var distTravelled: CGFloat = 0
    private var carSpawnerTop: CGFloat = 0
    private var carSpawnerBottom: CGFloat = 0
    private var speed: CGFloat = 0
    private var carX: CGFloat = 80
    private var carY: CGFloat = 56
    private var carAngle: CGFloat = 0
    private var carAngleOffset: CGFloat = 0
    private var carAngleOffsetSpeed: CGFloat = 0
    private var carSlowdownFrames: Int = 0
    private var speedTarget: CGFloat = 2
    private var lapsPassed = 0
    private var lapsCombo = 0
    private var score = 0
    private var speedingCombo = 0
    private var cars: [Car] = []
    private var mouseX: CGFloat = 80
    private var mouseY: CGFloat = 56
    private var holdBrake = false
    private var holdAccel = false
    private var pointerDown = false
    private var buttonHoldBrake = false
    private var buttonHoldAccel = false

    func update(_ dt: TimeInterval) {}

    func suspend() {
        paused = true
        holdBrake = false; holdAccel = false; pointerDown = false
        buttonHoldBrake = false; buttonHoldAccel = false
        FBAudio.shared.stopSFX("sfxBitMotor")
    }
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .menu, .systemPause:
            paused.toggle()
            if paused {
                holdBrake = false; holdAccel = false; pointerDown = false
                buttonHoldBrake = false; buttonHoldAccel = false
                FBAudio.shared.stopSFX("sfxBitMotor")
            }
        case .primary, .left:
            if paused { paused = false } else { buttonHoldBrake = true; buttonHoldAccel = false }
        case .secondary, .right, .extra:
            if paused { paused = false } else { buttonHoldAccel = true; buttonHoldBrake = false }
        case .up:
            if paused { paused = false } else { buttonHoldBrake = false; buttonHoldAccel = false }
        case .pointer(let raw, let phase):
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            mouseX = p.x; mouseY = p.y
            if phase == .began {
                if paused { paused = false; return }
                pointerDown = true
                holdAccel = p.x >= 80
                holdBrake = p.x < 80
            } else if phase == .moved {
                if pointerDown { holdAccel = p.x >= 80; holdBrake = p.x < 80 }
            } else {
                pointerDown = false
                holdAccel = false; holdBrake = false
            }
        default:
            break
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let s = r.width / surface.width
        if initializeRunFlag { initializeRun() }

        FBRenderer.fill(UIColor.black, rect: r, context: context)
        let lapSpacer: CGFloat = 1024
        let lapPosition = lapSpacer - (distTravelled.truncatingRemainder(dividingBy: lapSpacer))

        for l in 0..<6 {
            let xOff = (CGFloat(l) * 32) - floor(distTravelled.truncatingRemainder(dividingBy: 32))
            FBRenderer.fill(UIColor(red: 20/255, green: 60/255, blue: 20/255, alpha: 1), rect: CGRect(x: r.origin.x + xOff*s, y: r.origin.y, width: 32*s, height: 48*s), context: context)
            FBRenderer.fill(UIColor(red: 20/255, green: 60/255, blue: 20/255, alpha: 1), rect: CGRect(x: r.origin.x + xOff*s, y: r.origin.y + 48*s, width: 32*s, height: 48*s), context: context)
        }
        FBRenderer.fill(UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1), rect: CGRect(x: r.origin.x + lapPosition*s - 2*s, y: r.origin.y, width: 4*s, height: 108*s), context: context)

        if carSlowdownFrames < 0 { speedTarget = min(speedTarget + (1 / lapSpacer), 4) }

        if (distTravelled + carX) > (lapSpacer * CGFloat(lapsPassed + 1)) && !paused {
            let pointsGained = min(3 + (lapsCombo * 1), 10)
            score += pointsGained
            let state = FBGameState.shared
            state.tokens += pointsGained
            state.addTokensPerMinigame(id: 12, amount: pointsGained)
            if state.hiScores[12] < score { state.setRunHiScore(id: 12, value: score) }
            let overall = state.records.hiScoresOverall.count > 12 ? state.records.hiScoresOverall[12] : 0
            if score > overall { state.setOverallHiScore(id: 12, value: score) }
            lapsPassed += 1
            lapsCombo += 1
            speedingCombo += 1
        }

        // cars
        for car in cars {
            FBRenderer.fill(.gray, rect: CGRect(x: r.origin.x + (car.x - 6)*s, y: r.origin.y + (car.y - 4)*s, width: 12*s, height: 8*s), context: context)
        }
        // player
        FBRenderer.fill(.yellow, rect: CGRect(x: r.origin.x + (carX - 6)*s, y: r.origin.y + (carY - 4)*s, width: 12*s, height: 8*s), context: context)

        FBRenderer.fill(UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1), rect: CGRect(x: r.origin.x, y: r.origin.y + 108*s, width: 160*s, height: 36*s), context: context)
        FBRenderer.text("SCORE: \(score)", at: CGPoint(x: r.origin.x + 158*s, y: r.origin.y + 114*s), size: 7*s, color: UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1), align: .right, context: context)
        FBRenderer.text("\(Int(round(speed * 20))) MPH", at: CGPoint(x: r.origin.x + 158*s, y: r.origin.y + 124*s), size: 7*s, color: UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1), align: .right, context: context)
        FBRenderer.text("COMBO: \(lapsCombo)", at: CGPoint(x: r.origin.x + 158*s, y: r.origin.y + 134*s), size: 7*s, color: UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1), align: .right, context: context)

        if paused {
            FBAudio.shared.stopSFX("sfxBitMotor")
            FBRenderer.fill(UIColor(red: 51/255, green: 51/255, blue: 128/255, alpha: 1), rect: CGRect(x: r.origin.x, y: r.origin.y + 64*s, width: 160*s, height: 16*s), context: context)
            FBRenderer.text("PAUSED", at: CGPoint(x: r.origin.x + 80*s, y: r.origin.y + 69*s), size: 8*s, color: UIColor(red: 208/255, green: 208/255, blue: 224/255, alpha: 1), align: .center, context: context)
            return
        }

        stepRunning()
    }

    private func initializeRun() {
        distTravelled = 0; carSpawnerTop = 0; carSpawnerBottom = 0
        speed = 0; carX = 80; carY = 56; carAngle = 0
        carAngleOffset = 0; carAngleOffsetSpeed = 0; carSlowdownFrames = 0
        speedTarget = 2; lapsPassed = 0; lapsCombo = 0; score = 0
        paused = true; speedingCombo = 0
        cars.removeAll()
        mouseX = 80; mouseY = 56
        holdBrake = false; holdAccel = false; pointerDown = false
        buttonHoldBrake = false; buttonHoldAccel = false
        FBAudio.shared.stopSFX("sfxBitMotor")
        initializeRunFlag = false
    }

    private func stepRunning() {
        // collision
        var hit = false
        for car in cars {
            if hypot(car.x - carX, car.y - carY) <= 9 {
                hit = true
                break
            }
        }
        if hit {
            cars.removeAll()
            carAngleOffset = 1440
            carSlowdownFrames = 180
            speedTarget = 2
            lapsCombo = 0
            speedingCombo = 0
            FBAudio.shared.playSFX("sfxBitExplosion")
        }

        if carSlowdownFrames > 60 {
            speed += ((0 - speed) / 50)
        } else if (holdBrake || buttonHoldBrake) && !(holdAccel || buttonHoldAccel) {
            speed += ((1 - speed) / 50)
            speedingCombo = 0
        } else if (holdAccel || buttonHoldAccel) && !(holdBrake || buttonHoldBrake) {
            speed += ((5 - speed) / 200)
        } else {
            speed += ((speedTarget - speed) / 100)
        }
        FBAudio.shared.playLoopedSFX("sfxBitMotor", rate: Float(1.0 + Double(speed) * 0.2))

        carAngle = pointDirection(from: CGPoint(x: carX, y: carY), to: CGPoint(x: carX + 16, y: mouseY))
        let clampDiv = CGFloat(max(2, min(50, carSlowdownFrames / 2)))
        carX += ((mouseX - carX) / clampDiv)
        carY += ((min(96, max(16, mouseY)) - carY) / clampDiv)
        carX = min(160, max(0, carX))
        carY = min(104, max(8, carY))
        distTravelled += speed
        carSpawnerTop -= (speed + 1)
        carSpawnerBottom -= (speed - 1)
        carAngleOffset += carAngleOffsetSpeed
        carAngleOffsetSpeed = max(lerp(carAngleOffsetSpeed, (0 - carAngleOffset) / 2, 0.1), -30)
        carSlowdownFrames -= 1

        if carSpawnerTop <= 0 {
            let yChosen = Int.random(in: 0...2) * 16
            cars.append(Car(x: 168, y: CGFloat(yChosen + 16), angle: 180, speed: CGFloat.random(in: -0.5 ... -0.2)))
            if Int.random(in: 0...4) == 1 {
                cars.append(Car(x: 184, y: CGFloat(((yChosen + 16) % 32) + 16), angle: 180, speed: -0.25))
            }
            carSpawnerTop += CGFloat(Int.random(in: 24...80)) * 2.5
        }
        if carSpawnerBottom <= 0 {
            var yChosen = Int.random(in: 0...2) * 16
            cars.append(Car(x: 168, y: CGFloat(yChosen + 64), angle: 0, speed: 1))
            if Int.random(in: 0...2) == 2 {
                yChosen = (yChosen + 16 + (Int.random(in: 0...1) * 8)) % 32
                cars.append(Car(x: 184, y: CGFloat(yChosen + 64), angle: 0, speed: CGFloat.random(in: 0.9...1.1)))
            }
            carSpawnerBottom += CGFloat(Int.random(in: 24...80)) * 1.5
        }

        // move cars
        var i = 0
        while i < cars.count {
            cars[i].x += (cars[i].speed - speed)
            if cars[i].x < -24 || cars[i].x > 220 {
                cars.remove(at: i)
            } else {
                i += 1
            }
        }
        if !pointerDown { holdBrake = false; holdAccel = false }
    }

    private func pointDirection(from: CGPoint, to: CGPoint) -> CGFloat {
        CGFloat(atan2(from.y - to.y, to.x - from.x) * 180 / .pi)
    }
    private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
}
