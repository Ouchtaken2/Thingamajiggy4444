import UIKit

/// Native slice of the office/night loop. The state transitions and power math
/// follow oCamera_Create_0 and oCamera_Step_0 from the 2.2.2 dump; the GameMaker
/// 3D camera rig is represented as a fixed 2D logical surface for this pass.
final class FBOfficeScene: FBScene {
    let title = "Night Shift"
    var viewport: CGRect = .zero

    private let logical = CGSize(width: 640, height: 360)
    private let nightLength: Double = 360
    private let state = FBGameState.shared
    private let ai = FBAIManager()

    private var timer: Double = 0
    private var temperature: Double = 0
    private var brightness: Double = 0.5
    private var tick = 0
    private var message = ""
    private var messageTime: Double = 0
    private var maskDown = false
    private var flashlight = false
    private var jumpscareID: Int?
    private var jumpscareTimer: Double = 0

    private enum Zone: String {
        case leftDoor, rightDoor, monitor, fan, turnAround, mask, flashlight
    }

    private var zones: [Zone: CGRect] = [:]

    var onExit: (() -> Void)?

    init() {
        // oCamera_Create_0 defaults, using the guard-parameter values that
        // apply to a standard numbered night.
        state.power = 100
        state.doors = [false, false]
        state.camUp = false
        state.panelUp = false
        state.fan = false
        state.turnedAround = false
        // FBGameState.cam is zero-based for the native camera array; GML uses
        // one-based Cam values, so CAM 1 is index 0 here.
        state.cam = 0
        state.tvCam = [1, 0]
        state.tokens = 0
        timer = 0
        temperature = 0
        brightness = 0.5

        zones = [
            .leftDoor: CGRect(x: 16, y: 84, width: 104, height: 176),
            .rightDoor: CGRect(x: 520, y: 84, width: 104, height: 176),
            .monitor: CGRect(x: 234, y: 104, width: 172, height: 120),
            .fan: CGRect(x: 292, y: 12, width: 56, height: 44),
            .turnAround: CGRect(x: 236, y: 250, width: 168, height: 76),
            .mask: CGRect(x: 40, y: 288, width: 80, height: 52),
            .flashlight: CGRect(x: 520, y: 288, width: 80, height: 52)
        ]

        ai.configure(night: state.night, difficulty: state.difficulty)
        ai.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    }

    // MARK: FBScene

    func update(_ dt: TimeInterval) {
        tick += 1

        if messageTime > 0 { messageTime -= dt }

        // oCamera_Step_0: Usage = CamUp + Doors[0] + Doors[1] + Flashlight + Fan
        let usage = (state.camUp ? 1 : 0)
            + (state.doors[0] ? 1 : 0)
            + (state.doors[1] ? 1 : 0)
            + (flashlight ? 1 : 0)
            + (state.fan ? 1 : 0)
        let drainRate = 1.0
        let powerRate = 0.6
        state.drainPower((drainRate * Double(usage) * powerRate) / 180.0)

        if state.fan {
            temperature -= (2.0 / 60.0)
        } else {
            temperature += (0.6 / 60.0)
        }
        temperature = max(-40, min(40, temperature))

        timer += dt
        state.playtime += dt
        state.runTime += dt

        let hour = min(5, Int(timer / 60))
        ai.update(
            dt: dt,
            hour: hour,
            camUp: state.camUp,
            cam: state.cam,
            doors: state.doors,
            maskDown: maskDown
        )
        if ai.pendingPowerDrain > 0 {
            state.drainPower(ai.pendingPowerDrain)
            ai.pendingPowerDrain = 0
        }
        if jumpscareTimer > 0 { jumpscareTimer -= dt }

        if state.power <= 0 { brightness = min(brightness + 0.01, 1) }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let surface = FBRenderer.fitRect(logical: logical, in: bounds)

        // Office walls. The sprites are small tilable pieces; stretch them
        // across the logical surface for the first native slice.
        image("wallBack", index: 0, at: CGRect(x: 0, y: 0, width: 640, height: 200), surface: surface, context: context)
        image("wallLeft", index: 0, at: CGRect(x: 0, y: 0, width: 140, height: 300), surface: surface, context: context)
        image("wallBase", index: 0, at: CGRect(x: 0, y: 240, width: 640, height: 120), surface: surface, context: context)
        image("wallFront", index: 0, at: CGRect(x: 0, y: 288, width: 640, height: 72), surface: surface, context: context)

        if state.turnedAround {
            text("THE OFFICE IS BEHIND YOU", at: CGPoint(x: 178, y: 286), size: 15,
                 color: UIColor(white: 0.55, alpha: 1), surface: surface, context: context)
        } else {
            // Animated desk fan.
            let fanIndex = (tick / 6) % 3
            image("officeFan", index: fanIndex, at: zones[.fan]!, surface: surface, context: context)

            // Doors. A closed door is drawn brighter to read as "shut".
            for (side, zone) in [(0, Zone.leftDoor), (1, Zone.rightDoor)] {
                let rect = zones[zone]!
                image("door", index: 0, at: rect, surface: surface, context: context)
                if state.doors[side] {
                    FBRenderer.fill(UIColor.white.withAlphaComponent(0.12),
                                    rect: viewRect(rect, surface: surface), context: context)
                }
            }

            // Monitor / camera tablet.
            let monitorRect = zones[.monitor]!
            image("monitor", index: 0, at: monitorRect, surface: surface, context: context)
            if state.camUp {
                drawCameraView(surface: surface, context: context)
            }
        }

        if maskDown {
            FBRenderer.fill(UIColor.black.withAlphaComponent(0.72), rect: surface, context: context)
        } else if state.power <= 0 {
            FBRenderer.fill(UIColor.black.withAlphaComponent(0.42 * (1 - brightness)),
                            rect: surface, context: context)
        }

        drawHUD(surface: surface, context: context)
        if jumpscareTimer > 0 { drawJumpscare(surface: surface, context: context) }
    }

    func perform(_ action: FBAction) {
        switch action {
        case .pointer(let point, let phase):
            guard phase == .began else { return }
            let p = FBRenderer.logicalPoint(point, logical: logical, in: viewport)
            guard let zone = zones.first(where: { $0.value.contains(p) })?.key else { return }
            switch zone {
            case .leftDoor:
                state.toggleDoor(0)
                say(state.doors[0] ? "Left door closed" : "Left door open")
            case .rightDoor:
                state.toggleDoor(1)
                say(state.doors[1] ? "Right door closed" : "Right door open")
            case .monitor:
                setCamUp(!state.camUp)
            case .fan:
                state.fan.toggle()
                say(state.fan ? "Fan on" : "Fan off")
            case .turnAround:
                state.turnedAround.toggle()
                if state.turnedAround { setCamUp(false) }
            case .mask:
                maskDown.toggle()
                say(maskDown ? "Mask on" : "Mask off")
            case .flashlight:
                flashlight.toggle()
                say(flashlight ? "Flashlight on" : "Flashlight off")
            }
        case .primary:
            setCamUp(!state.camUp)
        case .left:
            if state.camUp { cycleCamera(-1) }
        case .right:
            if state.camUp { cycleCamera(1) }
        case .extra:
            if state.camUp { cycleCamera(1) }
        case .systemPause:
            break
        default:
            break
        }
    }

    func suspend() {}
    func resume() {}

    // MARK: Helpers

    private func say(_ value: String) {
        message = value
        messageTime = 1.8
    }

    private func setCamUp(_ up: Bool) {
        guard state.camUp != up else { return }
        state.camUp = up
        ai.monitorDidChange(up: up, maskDown: maskDown)
        say(up ? "Monitor up" : "Monitor down")
    }

    private func cycleCamera(_ delta: Int) {
        let count = FBCamera.allCases.count
        state.cam = (state.cam + delta + count) % count
        let camera = FBCamera(rawValue: state.cam) ?? .showStage
        say("CAM \(state.cam + 1) \(camera.title)")
    }

    private func triggerJumpscare(_ id: Int) {
        jumpscareID = id
        jumpscareTimer = 1.2
    }

    private func drawCameraView(surface: CGRect, context: CGContext) {
        let rect = zones[.monitor]!
        let camera = FBCamera(rawValue: state.cam) ?? .showStage
        image("cameraView", index: min(max(0, state.cam), 7), at: rect,
              surface: surface, context: context)

        for actor in ai.actors(on: state.cam) {
            let count = [6, 3, 3, 4][max(0, min(3, actor.id))]
            let index: Int
            if actor.id == 3 {
                let span = max(1, 360 - Double(ai.level(for: 3)) * 15)
                index = min(count - 1, Int(actor.phase / span * Double(count)))
            } else {
                index = (tick / 8) % count
            }
            image(ai.cameraSpriteSet(actor.id), index: index,
                  at: rect.insetBy(dx: 14, dy: 18), surface: surface, context: context)
        }

        image("cameraUI", index: (tick / 20) % 4, at: rect,
              surface: surface, context: context)

        let header = CGRect(x: rect.origin.x, y: rect.origin.y,
                            width: rect.width, height: 18)
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.72),
                        rect: viewRect(header, surface: surface), context: context)
        text("CAM \(state.cam + 1) \(camera.title)",
             at: CGPoint(x: rect.origin.x + 6, y: rect.origin.y + 4), size: 11,
             color: .green, surface: surface, context: context)
        text("‹   ›", at: CGPoint(x: rect.maxX - 28, y: rect.origin.y + 4), size: 12,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)

        var radarX = rect.origin.x + 8
        for id in [0, 1, 2, 3] {
            guard ai.level(for: id) > 0 else { continue }
            let icon = CGRect(x: radarX, y: rect.maxY - 18, width: 12, height: 12)
            image(ai.radarSpriteSet(id), index: 0, at: icon,
                  surface: surface, context: context)
            radarX += 15
        }
    }

    private func drawJumpscare(surface: CGRect, context: CGContext) {
        guard let id = jumpscareID else { return }
        let set = ai.jumpscareSpriteSet(id)
        let elapsed = max(0, 1.2 - jumpscareTimer)
        let index = min(2, Int(elapsed * 12))
        FBRenderer.fill(UIColor.black, rect: surface, context: context)
        image(set, index: index, at: CGRect(x: 0, y: 0, width: 640, height: 360),
              surface: surface, context: context)
    }

    private func viewRect(_ rect: CGRect, surface: CGRect) -> CGRect {
        CGRect(
            x: surface.origin.x + rect.origin.x * surface.width / logical.width,
            y: surface.origin.y + rect.origin.y * surface.height / logical.height,
            width: rect.width * surface.width / logical.width,
            height: rect.height * surface.height / logical.height
        )
    }

    private func image(_ set: String, index: Int, at rect: CGRect, surface: CGRect, context: CGContext) {
        FBRenderer.draw(FBAssets.shared.frame(set: set, index: index),
                        in: viewRect(rect, surface: surface), context: context)
    }

    private func text(_ value: String, at point: CGPoint, size: CGFloat, color: UIColor,
                      surface: CGRect, context: CGContext) {
        let p = CGPoint(
            x: surface.origin.x + point.x * surface.width / logical.width,
            y: surface.origin.y + point.y * surface.height / logical.height
        )
        FBRenderer.text(value, at: p, size: size * surface.width / logical.width,
                        color: color, context: context)
    }

    private func drawHUD(surface: CGRect, context: CGContext) {
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.55),
                        rect: CGRect(x: surface.origin.x, y: surface.origin.y,
                                     width: surface.width, height: 30 * surface.height / logical.height),
                        context: context)

        let hour = Int(timer / 60)
        let clock = hour == 0 ? "12 AM" : "\(hour) AM"
        text(clock, at: CGPoint(x: 10, y: 7), size: 13, color: .white, surface: surface, context: context)

        let powerWidth = CGFloat(max(0, min(100, state.power))) / 100 * 120
        let bar = CGRect(x: 66, y: 10, width: powerWidth, height: 10)
        let powerColor: UIColor = state.power > 30
            ? UIColor(red: 0.3, green: 0.85, blue: 0.4, alpha: 1)
            : UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 1)
        FBRenderer.fill(powerColor, rect: viewRect(bar, surface: surface), context: context)
        text("PWR", at: CGPoint(x: 194, y: 7), size: 11,
             color: UIColor(white: 0.7, alpha: 1), surface: surface, context: context)

        text("TOK \(state.tokens)", at: CGPoint(x: 236, y: 7), size: 11,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)
        text("TEMP \(Int(temperature))", at: CGPoint(x: 308, y: 7), size: 11,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)
        text("N\(state.night.sortValue)", at: CGPoint(x: 400, y: 7), size: 11,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)

        if messageTime > 0 {
            text(message, at: CGPoint(x: 178, y: 334), size: 12,
                 color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1),
                 surface: surface, context: context)
        }

        if timer >= nightLength {
            text("6 AM - SURVIVED", at: CGPoint(x: 206, y: 178), size: 22,
                 color: UIColor(red: 0.4, green: 0.9, blue: 0.5, alpha: 1),
                 surface: surface, context: context)
        }
    }
}
