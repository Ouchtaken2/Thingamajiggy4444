import UIKit

/// Native slice of the office/night loop. The state transitions and power math
/// follow oCamera_Create_0 and oCamera_Step_0 from the 2.2.2 dump; the GameMaker
/// 3D camera rig is represented as a fixed 2D logical surface for this pass.
final class FBOfficeScene: FBScene {
    let title = "Night Shift"
    var viewport: CGRect = .zero

    private let logical = CGSize(width: 640, height: 360)
    private var nightStart: Double { boss.nightStart }
    private var progressToMake: Double { boss.progressToMake }
    private let state = FBGameState.shared
    private let ai = FBAIManager()
    private let vents = FBVentManager()
    private let windows = FBWindowManager()
    private let camera = FBCameraManager()
    private let extended = FBExtendedAIManager()
    private let remaining = FBRemainingAIManager()
    private let windowThreats = FBWindowThreatManager()
    private let circus = FBCircusAIManager()
    private let nightmares = FBNightmareAIManager()
    /// FNAF-2 office group: Toy Chica, Withered Freddy, Withered Bonnie,
    /// Shadow Freddy and RWQFSFASXC.
    private let withered = FBWitheredAIManager()
    /// Schedule objective/overlay group: Toy Freddy, Circus Baby, Malhare.
    private let objective = FBScheduleObjectiveManager()
    /// Special threats: Lolbit, Nightmare Mangle, Yenndo, Bonnet.
    private let special = FBSpecialThreatManager()
    /// Popup/window threats: Dreadbear, LolzHax.
    private let popup = FBPopupThreatManager()
    /// Extra window threats: Roxy, Monty.
    private let extraWindow = FBExtraWindowManager()
    /// Hallway/door pressure: Big Top, Ralph.
    private let hallway = FBHallwayManager()
    /// Screen overlays: White Tiger, Doofas, Endoplush.
    private let overlays = FBOverlayThreatManager()
    /// Bon (82): office corner aggro + back-office shock reset.
    private let bon = FBBonManager()
    /// Glamrock Freddy (66): doorway lean/quip, door-slam triggers Gregory.
    private let glamrock = FBGlamrockFreddyManager()
    /// The Reagent (84): hallway/cam threat with simplified wet-floor block.
    private let reagent = FBReagentManager()
    /// Captain Cobalt (76): doorway puppet pirates + flashlight stun.
    private let captainCobalt = FBCaptainCobaltManager()
    /// Scraptrap (63): back-office task panel before kill timer.
    private let scraptrap = FBScraptrapManager()
    /// Glamrock Chica (69): window occupant + simplified pizza assembly.
    private let glamrockChica = FBGlamrockChicaManager()
    /// Spring-Bonnie (86): camera balls + turnaround throw.
    private let springBonnie = FBSpringBonnieManager()
    /// Jackie (74): office crank + simplified clockwise crank.
    private let jackie = FBJackieManager()
    /// Blank (80): turnaround drawing pages.
    private let blank = FBBlankManager()
    /// Archie (81): Freddy-or-Not deduction console.
    private let archie = FBArchieManager()
    /// Five-group batch: Sun&Moon 70, VIP 72, Mimic 73, SleepyMoon 78, Vlad&Clara 83.
    private let fiveGroup = FBFiveGroupManager()
    /// Schedule-only batch: Deedee 51, Rainbow 52, Ennard 53, Happy Frog 59, Orville 62.
    private let scheduleOnly = FBScheduleOnlyGroupManager()
    /// Happy Frog (59) full simplified math tablet.
    private let happyFrog = FBHappyFrogManager()
    /// Orville (62) remembered-card pick.
    private let orville = FBOrvilleManager()
    /// Deedee (51) fishing token steal.
    private let deedee = FBDeedeeManager()
    /// Chica's Magic Rainbow (52).
    private let rainbow = FBChicasMagicRainbowManager()
    /// Ennard (53).
    private let ennard = FBEnnardManager()
    /// Four-group batch.
    private let trashGang = FBTrashGangManager()
    private let grimmFoxy = FBGrimmFoxyManager()
    private let ignitedFreddy = FBIgnitedFreddyManager()
    private let funtimeChica = FBFuntimeChicaManager()
    /// Custom-night minigame threats: Coffee, Animdude, Security, DJ Music Man, Foxy.EXE.
    private let minigameThreats = FBMicMinigameThreatManager()
    /// Nightmare finale + FNAF-4 style office variants: Nightmare, Freddle,
    /// Nightmare Bonnie, Chica, Nightmare Foxy.
    private let nightmareVariants = FBNightmareVariantManager()
    /// Simplified Fredbear boss attack sequence (boss route 4 / BossMode 3).
    private let bossFredbear = FBBossFredbearManager()
    /// Simplified remaining office characters: Felix (119) debt 6AM hook, Phone Guy (128) mute indicator.
    private let officeCharacters = FBOfficeCharacterManager()

    /// Route selection from oCamera_Create_0 (Night 6 / Custom only).
    private var boss = FBBossRoute.resolve(night: .number(1), route: 0)
    /// Boss routes swap the camera tablet for a route panel. Route 2 describes
    /// it as a handheld monitor; the other two routes reuse the tablet frame.
    private var bossPanelUp = false
    /// Set when the active route's final phase is cleared.
    private var bossCompleted = false
    private var bossResultNote = ""
    /// Host hand-off: the office stays alive while a boss minigame is shown.
    var onBossMinigame: ((FBBossMode) -> Void)?

    private var timer: Double = 0
    private var brightness: Double = 0.5
    private var tick = 0
    private var lastPointer: CGPoint = .zero
    private var hudsonWarningPlaying = false
    private var lastClockTickMark = -1
    private var message = ""
    private var messageTime: Double = 0
    private var maskDown = false
    private var flashlight = false
    private var fanLoopActive = false
    private var powerOutTriggered = false
    private var jumpscareID: Int?
    private var jumpscareTimer: Double = 0
    /// Set when a jumpscare fires. The GML hands the room over to oJumpscare
    /// and restarts the night; the native slice freezes the office instead and
    /// lets the host reopen Night Shift.
    private var gameOver = false
    /// Set when the night is cleared or a boss route is completed.
    private var nightEnded = false
    private var nightEndCalled = false
    private var nightEndTimer: Double = 0
    private var gameOverEndTimer: Double = 0
    private var routeCompleteTimer: Double = 0
    /// Host hand-off for the room flow.
    var onNightEnd: ((Bool) -> Void)?

    private enum Zone: String {
        case leftDoor, rightDoor, monitor, fan, turnAround, mask, flashlight, lure, heater, shock, wetFloor, scraptrapPanel, scraptrapTask, glamrockTopping, glamrockSubmit, springBonnieBall, springBonnieThrow, jackieCrank, blankPaper, blankSubmit, archieMachine, archieGuess, orvilleCard
    }

    private var zones: [Zone: CGRect] = [:]

    /// Native stand-in for the "Reset Music" camera button (`oCamButtonSpecial`).
    private var musicResetRect: CGRect {
        guard let monitor = zones[.monitor] else { return .zero }
        return CGRect(x: monitor.minX + 6, y: monitor.maxY - 22,
                      width: 64, height: 16)
    }

    var onExit: (() -> Void)?

    init() {
        // oCamera_Create_0 route selection runs before the office defaults.
        boss = FBBossRoute.resolve(night: state.night, route: state.route)

        bossCompleted = false
        bossResultNote = ""
        nightEnded = false
        nightEndCalled = false
        nightEndTimer = 0
        gameOverEndTimer = 0
        routeCompleteTimer = 0

        // oCamera_Create_0 defaults, using the guard-parameter values that
        // apply to a standard numbered night.
        state.power = 100
        state.doors = [false, false]
        state.camUp = false
        state.panelUp = false
        state.fan = false
        state.turnedAround = false
        flashlight = false
        state.flashlight = false
        // FBGameState.cam is zero-based for the native camera array; GML uses
        // one-based Cam values, so CAM 1 is index 0 here.
        state.cam = 0
        state.savedCam = 1
        state.tvCam = [1, 0]
        state.tokens = 0
        timer = boss.nightStart
        state.temperature = 0
        brightness = boss.brightness(forPhase: state.bossPhase)

        // oCamera_Create_0: DrainRate = lerp(NightSpeedup, 1, 0.25), forced to 2
        // on the Fredbear route. global.Progress starts at Timer offset.
        state.nightSpeedup = boss.nightSpeedup
        state.baseBrightness = boss.baseBrightness
        state.drainRate = boss.drainRate
        state.progress = timer
        state.progressToMake = boss.progressToMake
        state.bossTimer = 0
        state.bossPhase = 0
        bossPanelUp = false

        zones = [
            .leftDoor: CGRect(x: 16, y: 84, width: 104, height: 176),
            .rightDoor: CGRect(x: 520, y: 84, width: 104, height: 176),
            .monitor: CGRect(x: 234, y: 104, width: 172, height: 120),
            .fan: CGRect(x: 292, y: 12, width: 56, height: 44),
            .turnAround: CGRect(x: 236, y: 250, width: 168, height: 76),
            .mask: CGRect(x: 40, y: 288, width: 80, height: 52),
            .flashlight: CGRect(x: 520, y: 288, width: 80, height: 52),
            // Native controls for global.AudioLureX/Y and global.Heater.
            .lure: CGRect(x: 148, y: 250, width: 72, height: 34),
            .heater: CGRect(x: 420, y: 250, width: 72, height: 34),
            .shock: CGRect(x: 250, y: 210, width: 140, height: 24),
            .wetFloor: CGRect(x: 148, y: 218, width: 72, height: 30),
            .scraptrapPanel: CGRect(x: 236, y: 236, width: 96, height: 30),
            .scraptrapTask: CGRect(x: 248, y: 300, width: 144, height: 24),
            .glamrockTopping: CGRect(x: 250, y: 240, width: 140, height: 24),
            .glamrockSubmit: CGRect(x: 250, y: 300, width: 140, height: 24),
            .springBonnieBall: CGRect(x: 480, y: 240, width: 100, height: 60),
            .springBonnieThrow: CGRect(x: 250, y: 300, width: 140, height: 24),
            .jackieCrank: CGRect(x: 250, y: 240, width: 140, height: 60),
            .blankPaper: CGRect(x: 250, y: 240, width: 140, height: 24),
            .blankSubmit: CGRect(x: 250, y: 300, width: 140, height: 24),
            .archieMachine: CGRect(x: 250, y: 240, width: 140, height: 24),
            .archieGuess: CGRect(x: 250, y: 300, width: 140, height: 24),
            .orvilleCard: CGRect(x: 200, y: 220, width: 240, height: 100)
        ]

        state.maskDown = false
        state.heater = false
        FBAudio.shared.stopSFX("sfxHeater")
        // 2.2.3 oCamera_Create_0: office ambience loop at gain 0.3 (simplified; no exclusions).
        FBAudio.shared.playLoopedSFX("sfxAmbience", volume: 0.3)
        // oCamera_Create_0 resets global.AILevels on every numbered night.
        state.aiLevels = [Int](repeating: 0, count: 201)
        ai.configure(night: state.night, difficulty: state.difficulty)
        ai.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
        vents.configure(night: state.night)
        vents.onJumpscare = { [weak self] id, _ in self?.triggerJumpscare(id) }
        windows.configure(night: state.night)
        windows.onJumpscare = { [weak self] id, _ in self?.triggerJumpscare(id) }
        camera.configure(night: state.night, difficulty: state.difficulty)
        camera.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
        camera.onMonitorForceDown = { [weak self] in self?.forceMonitorDown() }
    extended.configure(night: state.night, difficulty: state.difficulty)
    extended.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    remaining.configure(night: state.night, difficulty: state.difficulty)
    remaining.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    windowThreats.configure(night: state.night, difficulty: state.difficulty)
    windowThreats.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    circus.configure(night: state.night, difficulty: state.difficulty)
    circus.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    nightmares.configure(night: state.night, difficulty: state.difficulty)
    nightmares.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    nightmares.onPlushtrapScare = { [weak self] in self?.say("Plushtrap scared") }
    withered.configure(night: state.night, difficulty: state.difficulty)
    withered.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    // oWitheredBonnie calls disable_camera(1/30) every Attack frame.
    withered.onCameraBlocked = { [weak self] in self?.forceMonitorDown() }
    objective.configure(night: state.night, difficulty: state.difficulty)
    objective.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    special.configure(night: state.night, difficulty: state.difficulty)
    special.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    special.onDisableAudioLure = { [weak self] _, slot in
        if slot == 1 { self?.state.audioLureAlt = (0, -1) } else { self?.state.audioLure = (0, -1) }
    }
    popup.configure(night: state.night, difficulty: state.difficulty)
    popup.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    extraWindow.configure(night: state.night, difficulty: state.difficulty)
    extraWindow.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    hallway.configure(night: state.night, difficulty: state.difficulty)
    hallway.onJumpscare = { [weak self] id, _ in self?.triggerJumpscare(id) }
    overlays.configure(night: state.night, difficulty: state.difficulty)
    bon.configure(night: state.night, difficulty: state.difficulty)
    bon.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    glamrock.configure(night: state.night, difficulty: state.difficulty)
    glamrock.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    reagent.configure(night: state.night, difficulty: state.difficulty)
    reagent.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    captainCobalt.configure(night: state.night, difficulty: state.difficulty)
    captainCobalt.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    scraptrap.configure(night: state.night, difficulty: state.difficulty)
    scraptrap.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    glamrockChica.configure(night: state.night, difficulty: state.difficulty)
    glamrockChica.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    springBonnie.configure(night: state.night, difficulty: state.difficulty)
    springBonnie.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    jackie.configure(night: state.night, difficulty: state.difficulty)
    jackie.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    blank.configure(night: state.night, difficulty: state.difficulty)
    blank.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    archie.configure(night: state.night, difficulty: state.difficulty)
    archie.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    fiveGroup.configure(night: state.night, difficulty: state.difficulty)
    fiveGroup.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    scheduleOnly.configure(night: state.night, difficulty: state.difficulty)
    happyFrog.configure(night: state.night, difficulty: state.difficulty)
    happyFrog.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    orville.configure(night: state.night, difficulty: state.difficulty)
    orville.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    deedee.configure(night: state.night, difficulty: state.difficulty)
    deedee.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    rainbow.configure(night: state.night, difficulty: state.difficulty)
    ennard.configure(night: state.night, difficulty: state.difficulty)
    ennard.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    trashGang.configure(night: state.night, difficulty: state.difficulty)
    grimmFoxy.configure(night: state.night, difficulty: state.difficulty)
    grimmFoxy.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    ignitedFreddy.configure(night: state.night, difficulty: state.difficulty)
    ignitedFreddy.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    funtimeChica.configure(night: state.night, difficulty: state.difficulty)
    minigameThreats.configure(night: state.night, difficulty: state.difficulty)
    minigameThreats.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    nightmareVariants.configure(night: state.night, difficulty: state.difficulty, fredbearRoute: boss.mode == .fredbear)
    nightmareVariants.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    bossFredbear.configure(night: state.night, difficulty: state.difficulty, bossMode: boss.mode)
    bossFredbear.onJumpscare = { [weak self] id, side in self?.triggerJumpscare(id) }
    officeCharacters.configure(night: state.night, difficulty: state.difficulty)
    officeCharacters.onJumpscare = { [weak self] id in self?.triggerJumpscare(id) }
    }

    // MARK: FBScene

    func update(_ dt: TimeInterval) {
        FBAudio.shared.updateReverbInstanceGains(dt: dt)
        FBAudio.shared.updateAudioGroupGains(dt: dt)
        tick += 1

        if gameOver {
            if jumpscareTimer > 0 { jumpscareTimer -= dt }
            if !nightEndCalled {
                gameOverEndTimer -= dt
                if gameOverEndTimer <= 0 {
                    nightEndCalled = true
                    onNightEnd?(false)
                }
            }
            return
        }
        if nightEnded {
            nightEndTimer -= dt
            if nightEndTimer <= 0 && !nightEndCalled {
                nightEndCalled = true
                onNightEnd?(true)
            }
            return
        }
        if bossCompleted {
            routeCompleteTimer -= dt
            if routeCompleteTimer <= 0 && !nightEndCalled {
                nightEndCalled = true
                onNightEnd?(true)
            }
            return
        }

        if messageTime > 0 { messageTime -= dt }

        // oCamera_Step_0: Usage = CamUp + Doors[0] + Doors[1] + Flashlight + Fan
        let usage = (state.camUp ? 1 : 0)
            + (state.doors[0] ? 1 : 0)
            + (state.doors[1] ? 1 : 0)
            + (flashlight ? 1 : 0)
            + (state.fan ? 1 : 0)
        let powerRate = 0.6
        state.drainPower((state.drainRate * Double(usage) * powerRate) / 180.0)

        if state.fan {
            state.temperature -= (2.0 / 60.0)
        } else if boss.mode != .happiestDay {
            // oCamera_Step_0 skips ambient heat while BossMode 1 is active.
            state.temperature += (0.6 / 60.0)
        }
        state.temperature = max(-40, min(40, state.temperature))
        if (!state.fan || boss.fanDisabled) && fanLoopActive {
            FBAudio.shared.stopSFX("sfxFan")
            fanLoopActive = false
        }
        if boss.fanDisabled { state.fan = false }

        state.playtime += dt
        state.runTime += dt
        if boss.clockFrozen {
            // BossMode 1/2 skip the clock block entirely: global.Timer stays at
            // its start value and global.Progress stays 0.
            state.progress = 0
            state.bossTimer += dt
        } else {
            timer += dt
            state.progress = timer
        }

        let hour = min(5, Int(timer / 60))
        if !nightEnded && !bossCompleted && timer >= progressToMake {
            // GML jumpscare_at_6AM: Toy Freddy / Circus Baby / Chipper win-prevent checks.
            if !boss.isBossNight && (objective.toyFreddyJumpscareAt6AM()
                || objective.circusBabyJumpscareAt6AM()
                || objective.chipperJumpscareAt6AM()
                || blank.jumpscareAt6AM()
                || archie.jumpscareAt6AM()
                || fiveGroup.jumpscareAt6AM()
                || orville.jumpscareAt6AM()
                || officeCharacters.felixJumpscareAt6AM()) {
                return
            }
            nightEnded = true
            nightEndTimer = 2
        }
        state.maskDown = maskDown
        state.flashlight = flashlight

        // oCamera_Step_1 exits when BossMode != 0, so the normal hourly AI
        // schedule never runs during a boss route.
        if !boss.isBossNight {
            ai.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                cam: state.cam,
                doors: state.doors,
                maskDown: maskDown
            )
        }

        // BB/JJ write 1/60 per step to the tool timers; decay by real dt so
        // the tools stay jammed only while the character is in the office.
        state.flashlightDisabled = max(0, state.flashlightDisabled - dt)
        state.doorsDisabled = max(0, state.doorsDisabled - dt)
        for i in state.doorToolsDisabled.indices {
            state.doorToolsDisabled[i] = max(0, state.doorToolsDisabled[i] - dt)
        }
        if !boss.isBossNight {
            vents.update(hour: hour)
            windows.update(hour: hour)
            camera.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                cam: state.cam,
                flashlight: flashlight,
                doors: state.doors
            )
            extended.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                cam: state.cam,
                flashlight: flashlight,
                doors: state.doors
            )
            remaining.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                cam: state.cam,
                doors: state.doors
            )
            windowThreats.update(
                dt: dt,
                hour: hour,
                maskDown: maskDown
            )
            circus.update(
                dt: dt,
                hour: hour,
                doors: state.doors
            )
            nightmares.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                gmlCam: state.cam + 1,
                flashlight: flashlight,
                flashX: state.flashlightAimX,
                doors: state.doors,
                turnedAround: state.turnedAround
            )
            withered.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                flashlight: flashlight,
                flashX: state.flashlightAimX,
                maskDown: maskDown,
                doors: state.doors,
                turnedAround: state.turnedAround,
                nightmarionneSide: nightmares.level(for: FBNightmareAIManager.nightmarionneID) > 0
                    ? nightmares.nightmarionne.side : nil,
                mrHippoInOffice: vents.actors[32]?.mode == "Office"
            )
            objective.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                cam: state.cam
            )
            if state.camUp && objective.shouldDisableCamera(camUp: state.camUp) {
                forceMonitorDown()
            }
            if objective.toyFreddy.rushTo6AM {
                timer = max(timer, 358)
                state.progress = timer
            }
            special.update(
                dt: dt,
                hour: hour,
                camUp: state.camUp,
                turnedAround: state.turnedAround
            )
            popup.update(
                dt: dt,
                hour: hour,
                windowAvailable: state.windowOccupant < 0 || state.windowOccupant == FBPopupThreatManager.dreadbearID
            )
            extraWindow.update(dt: dt, hour: hour)
            hallway.update(dt: dt, hour: hour, camUp: state.camUp, cam: state.cam)
            let wind = overlays.update(dt: dt, hour: hour, pointer: lastPointer)
            if wind.x != 0 || wind.y != 0 {
                lastPointer.x = min(max(0, lastPointer.x + wind.x), 640)
                lastPointer.y = min(max(0, lastPointer.y + wind.y), 360)
                state.flashlightAimX = (Double(lastPointer.x) - 320) * 2
            }
            bon.update(dt: dt, hour: hour)
            glamrock.update(dt: dt, hour: hour)
            reagent.update(dt: dt, hour: hour)
            captainCobalt.update(
                dt: dt, hour: hour,
                flashlight: flashlight, flashX: state.flashlightAimX,
                camUp: state.camUp, doors: state.doors
            )
            scraptrap.update(dt: dt, hour: hour, timer: timer)
            glamrockChica.update(
                dt: dt, hour: hour, camUp: state.camUp,
                windowAvailable: state.windowOccupant < 0 || state.windowOccupant == FBGlamrockChicaManager.id
            )
            springBonnie.update(dt: dt, hour: hour, camUp: state.camUp, currentCam: state.cam + 1)
            jackie.update(dt: dt, hour: hour, camUp: state.camUp, turnedAround: state.turnedAround)
            blank.update(dt: dt, hour: hour)
            archie.update(dt: dt, hour: hour)
            fiveGroup.update(dt: dt, hour: hour, timer: timer)
            scheduleOnly.update(dt: dt, hour: hour)
            happyFrog.update(dt: dt, hour: hour)
            orville.update(dt: dt, hour: hour, timer: timer)
            deedee.update(dt: dt, hour: hour)
            rainbow.update(dt: dt, hour: hour)
            ennard.update(dt: dt, hour: hour)
            trashGang.update(dt: dt, hour: hour)
            grimmFoxy.update(dt: dt, hour: hour, flashlight: flashlight)
            ignitedFreddy.update(
                dt: dt, hour: hour, flashlight: flashlight,
                windowAvailable: state.windowOccupant < 0 || state.windowOccupant == FBIgnitedFreddyManager.id
            )
            funtimeChica.update(dt: dt, hour: hour)
            minigameThreats.update(dt: dt, hour: hour, timer: timer, pointer: lastPointer)
            nightmareVariants.update(dt: dt, hour: hour, timer: timer, maskDown: maskDown, flashlight: flashlight, flashX: state.flashlightAimX)
        }

        // Boss route 4 (BossMode 3) drives the simplified Fredbear boss attack.
        bossFredbear.update(dt: dt, boss: boss, timer: timer, maskDown: maskDown, flashlight: flashlight, flashX: state.flashlightAimX, doors: state.doors)
        officeCharacters.update(dt: dt, hour: hour, bossMode: boss.mode)

        if ai.pendingPowerDrain > 0 {
            state.drainPower(ai.pendingPowerDrain)
            ai.pendingPowerDrain = 0
        }
        if extended.pendingPowerDrain > 0 {
            state.drainPower(extended.pendingPowerDrain)
            extended.pendingPowerDrain = 0
        }
        if jumpscareTimer > 0 { jumpscareTimer -= dt }

        if state.power <= 0 {
            if !powerOutTriggered {
                powerOutTriggered = true
                FBAudio.shared.playSFX("sfxPowerDown")
                // 2.2.3 oCamera_Step_0: doors drop on power out.
                FBAudio.shared.playSFX("sfxDoor")
                if flashlight {
                    flashlight = false
                    state.flashlight = false
                    FBAudio.shared.playSFX("sfxFlashlightOff")
                }
                if fanLoopActive {
                    FBAudio.shared.stopSFX("sfxFan")
                    fanLoopActive = false
                }
                if state.heater {
                    state.heater = false
                    FBAudio.shared.stopSFX("sfxHeater")
                }
                if hudsonWarningPlaying {
                    FBAudio.shared.stopSFX("sfxHudsonWarning")
                    hudsonWarningPlaying = false
                }
            }
            brightness = min(brightness + 0.01, 1)
        }

        // 2.2.3 oCamera_Step_0: low-power Hudson warning loop (simplified: power <= 20%).
        let wantHudson = !gameOver && state.power > 0 && state.power <= 20
        if wantHudson != hudsonWarningPlaying {
            hudsonWarningPlaying = wantHudson
            if wantHudson { FBAudio.shared.playLoopedSFX("sfxHudsonWarning") }
            else { FBAudio.shared.stopSFX("sfxHudsonWarning") }
        }
        // 2.2.3 oCamera_Step_0: periodic clock tick (every 5 in-game seconds, simplified).
        let tickMark = Int(timer)
        if !gameOver && tickMark != lastClockTickMark && tickMark > 0 && tickMark % 5 == 0 {
            FBAudio.shared.playSFX("sfxClockTicking")
            lastClockTickMark = tickMark
        } else if tickMark != lastClockTickMark {
            lastClockTickMark = tickMark
        }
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
            if scraptrap.isActive, let rect = zones[.scraptrapPanel] {
                FBRenderer.fill(UIColor(red: 0.4, green: 0.5, blue: 0.7, alpha: 1),
                                rect: viewRect(rect, surface: surface), context: context)
                text("PANEL", at: CGPoint(x: rect.minX + 24, y: rect.minY + 10), size: 10, color: .white, surface: surface, context: context)
            }
            drawScraptrapPanel(surface: surface, context: context)
            drawGlamrockChicaPanel(surface: surface, context: context)
            drawSpringBonniePanel(surface: surface, context: context)
            drawBlankArchiePanels(surface: surface, context: context)
            drawFiveGroup(surface: surface, context: context)
            if bon.isVisible {
                drawShockButton(surface: surface, context: context)
                let status = String(format: "BON AGGRO %.0f%%  ZAPS %d", bon.aggroDisplay * 100, bon.lives)
                let color: UIColor = bon.activated
                    ? UIColor(red: 1.0, green: 0.35, blue: 0.3, alpha: 1)
                    : UIColor(red: 0.8, green: 0.85, blue: 1.0, alpha: 1)
                text(status, at: CGPoint(x: 230, y: 240), size: 10, color: color, surface: surface, context: context)
            }
        } else {
            // Animated desk fan.
            let fanIndex = (tick / 6) % 3
            image("officeFan", index: fanIndex, at: zones[.fan]!, surface: surface, context: context)
            drawWindowView(surface: surface, context: context)
            drawWitheredBackLayer(surface: surface, context: context)
            drawBonLayer(surface: surface, context: context)
            drawReagentLayer(surface: surface, context: context)
            drawCaptainCobaltLayer(surface: surface, context: context)
            drawJackieLayer(surface: surface, context: context)

            // Doors. A closed door is drawn brighter to read as "shut".
            for (side, zone) in [(0, Zone.leftDoor), (1, Zone.rightDoor)] {
                let rect = zones[zone]!
                image("door", index: 0, at: rect, surface: surface, context: context)
                if state.doors[side] {
                    FBRenderer.fill(UIColor.white.withAlphaComponent(0.12),
                                    rect: viewRect(rect, surface: surface), context: context)
                }
            }

            drawDJMusicManLaserDoor(surface: surface, context: context)
            drawDJMusicManPhysicalHands(surface: surface, context: context)
            drawVentEyes(surface: surface, context: context)
            drawWitheredFrontLayer(surface: surface, context: context)
            drawRodneyLayer(surface: surface, context: context)
            drawSpecialThreatLayer(surface: surface, context: context)
            drawPopupThreatLayer(surface: surface, context: context)
            drawCameraPuzzleOfficeLayer(surface: surface, context: context)
            drawRemainingOfficeLayer(surface: surface, context: context)
            drawWindowThreatLayer(surface: surface, context: context)
            drawCircusLayer(surface: surface, context: context)
            drawNightmareLayer(surface: surface, context: context)
            drawMinigameThreats(surface: surface, context: context)
            drawNightmareVariants(surface: surface, context: context)

            // Monitor / camera tablet.
            let monitorRect = zones[.monitor]!
            image("monitor", index: 0, at: monitorRect, surface: surface, context: context)
            if bossPanelUp {
                drawBossPanel(surface: surface, context: context)
            } else if state.camUp {
                drawCameraView(surface: surface, context: context)
            }
        }

        if maskDown {
            FBRenderer.fill(UIColor.black.withAlphaComponent(0.72), rect: surface, context: context)
        } else if state.power <= 0 || withered.shadowLightOverride != nil {
            // oShadowFreddy drives global.Brightness while its power-out
            // illusion runs; otherwise the power-out ramp below owns it.
            let effective = withered.shadowLightOverride ?? brightness
            FBRenderer.fill(UIColor.black.withAlphaComponent(0.42 * (1 - effective)),
                            rect: surface, context: context)
        }

        // Route brightness: Happiest Day starts at 0.8 and drops to 0.5 after
        // the first phase (oCamera_Create_0). Represented as a light vignette.
        if boss.mode == .happiestDay && state.power > 0 {
            let alpha = CGFloat(max(0, 1 - boss.brightness(forPhase: state.bossPhase)) * 0.35)
            FBRenderer.fill(UIColor.black.withAlphaComponent(alpha),
                            rect: surface, context: context)
        }

        if state.camUp && !boss.isBossNight {
            drawShockButton(surface: surface, context: context)
        }
        if bossFredbear.bossAttackActive {
            text("FREDDY BOSS ATTACK", at: CGPoint(x: 8, y: 8), size: 12,
                 color: UIColor(red: 1, green: 0.5, blue: 0.2, alpha: 1),
                 surface: surface, context: context)
        }
        drawHUD(surface: surface, context: context)
        if bossCompleted {
            drawBossComplete(surface: surface, context: context)
        }
        if jumpscareTimer > 0 {
            drawJumpscare(surface: surface, context: context)
        } else if gameOver {
            drawGameOver(surface: surface, context: context)
        }
    }

    /// Placeholder for the GML game-over room (`oJumpscare` destroys the office
    /// and oMenu takes over). Night flow is a later milestone.
    private func drawGameOver(surface: CGRect, context: CGContext) {
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.88), rect: surface, context: context)
        text("GAME OVER", at: CGPoint(x: 236, y: 148), size: 26,
             color: UIColor(red: 0.9, green: 0.2, blue: 0.15, alpha: 1),
             surface: surface, context: context)
        text("Use the overlay menu to restart Night Shift.",
             at: CGPoint(x: 176, y: 190), size: 11,
             color: UIColor(white: 0.75, alpha: 1),
             surface: surface, context: context)
    }

    func perform(_ action: FBAction) {
        // A jumpscare or completed route ends the run until the host menu opens
        // a fresh scene.
        guard !gameOver, !bossCompleted else { return }
        switch action {
        case .pointer(let point, let phase):
            let p = FBRenderer.logicalPoint(point, logical: logical, in: viewport)
            if flashlight || phase == .began {
                // Map the 640-wide logical office onto the GML projected X
                // range centred on 1344, which every flashlight check uses.
                state.flashlightAimX = (p.x - 320) * 2
            }
            if phase == .moved {
                special.bonnetPointerDrag(to: p)
                lastPointer = p
                return
            }
            if phase == .ended || phase == .cancelled {
                special.bonnetPointerUp(from: p, previous: lastPointer)
                lastPointer = p
                return
            }
            guard phase == .began else { return }
            lastPointer = p
            if popup.lolzhaxVisible, popup.clickLolzHax(at: p, in: popup.lolzhaxPanelRect) {
                say("LolzHax summoned")
                return
            }
            if popup.dreadbearActive, !state.camUp {
                let leftBowl = CGRect(x: 170, y: 250, width: 70, height: 40)
                let rightBowl = CGRect(x: 400, y: 250, width: 70, height: 40)
                if leftBowl.contains(p) {
                    if popup.clickCandy(side: 0) { say("Dreadbear fed") }
                    return
                }
                if rightBowl.contains(p) {
                    if popup.clickCandy(side: 1) { say("Dreadbear fed") }
                    return
                }
            }
            if !state.camUp, special.bonnetPointerDown(at: p) {
                return
            }
            // oCamButtonSpecial: "Reset Music" only appears on CAM 6.
            if state.camUp, state.cam == FBCameraManager.marionetteCamera,
               camera.musicBox != nil, musicResetRect.contains(p) {
                camera.resetMusicBox()
                FBAudio.shared.playSFX("sfxClick")
                say("Music box rewound")
                return
            }
            // Boss routes expose their content from the monitor/tablet panel.
            if boss.isBossNight, bossPanelUp, bossStartRect.contains(p) {
                startBossMinigame()
                return
            }
            if remaining.twistedInOffice {
                if remaining.clickTwisted(at: p, in: viewport) {
                    say("Twisted Wolf dismissed")
                    return
                }
            }
            if windowThreats.clickMrHugs(at: p, in: viewport) {
                say("Mr Hugs hit")
                return
            }
            // oCupcake_Step_0: click the cupcake while the office is visible.
            if !state.camUp, withered.clickCupcake(at: p) {
                say("Cupcake kicked")
                return
            }
            if state.camUp && circus.clickBallora(gmlCam: state.cam + 1) {
                say("Minireena cleared")
                return
            }
            if state.camUp, objective.clickBidybab(gmlCam: state.cam + 1) {
                say("Bidybab caught")
                return
            }
            if state.camUp, zones[.monitor]?.contains(p) == true,
               nightmares.clickNightmareBB(gmlCam: state.cam + 1) {
                say("Nightmare BB hit")
                return
            }
            if state.camUp, special.nightmareMangleActive,
               CGRect(x: 470, y: 292, width: 90, height: 20).contains(p) {
                special.clickNightmareMangleLure(slot: 0)
                say("NM lure set")
                return
            }
            if officeCharacters.phoneActive, CGRect(x: 430, y: 4, width: 80, height: 22).contains(p) {
                officeCharacters.muteCall(); say("Call muted"); return
            }
            if minigameThreats.handleTap(at: p) { return }
            if nightmareVariants.handleTap(at: p) { return }
            // 2.2.3 oWall/oNoseHonkHitbox: poster nose honk easter egg.
            if !state.camUp && !state.turnedAround && CGRect(x: 300, y: 90, width: 40, height: 40).contains(p) {
                FBAudio.shared.playSFX("sfxNoseHonk")
                return
            }
            guard let zone = zones.first(where: { $0.value.contains(p) })?.key else { return }
            switch zone {
            case .leftDoor:
                if hallway.pushBigTop(side: 0) {
                    say("Pushed Big Top")
                } else if boss.doorsDisabled {
                    FBAudio.shared.playSFX("sfxError")
                    say("Doors offline")
                } else if state.doorsDisabled > 0 || (state.doorToolsDisabled.indices.contains(0) && state.doorToolsDisabled[0] > 0) {
                    FBAudio.shared.playSFX("sfxError")
                    say("Doors jammed")
                } else if glamrock.functionallyHit && glamrock.doorSide == -1 {
                    FBAudio.shared.playSFX("sfxError")
                    say("Door blocked")
                } else {
                    state.toggleDoor(0)
                    FBAudio.shared.playSFX(
                        "sfxDoor",
                        rate: state.doors[0] ? 1.0 : 1.1,
                        pan: -0.4
                    )
                    if state.doors[0] { glamrock.onDoorClosed(side: 0) }
                    say(state.doors[0] ? "Left door closed" : "Left door open")
                }
            case .rightDoor:
                if hallway.pushBigTop(side: 1) {
                    say("Pushed Big Top")
                } else if boss.doorsDisabled {
                    FBAudio.shared.playSFX("sfxError")
                    say("Doors offline")
                } else if state.doorsDisabled > 0 || (state.doorToolsDisabled.indices.contains(1) && state.doorToolsDisabled[1] > 0) {
                    FBAudio.shared.playSFX("sfxError")
                    say("Doors jammed")
                } else if glamrock.functionallyHit && glamrock.doorSide == 1 {
                    FBAudio.shared.playSFX("sfxError")
                    say("Door blocked")
                } else {
                    state.toggleDoor(1)
                    FBAudio.shared.playSFX(
                        "sfxDoor",
                        rate: state.doors[1] ? 1.0 : 1.1,
                        pan: 0.4
                    )
                    if state.doors[1] { glamrock.onDoorClosed(side: 1) }
                    say(state.doors[1] ? "Right door closed" : "Right door open")
                }
            case .monitor:
                setCamUp(!monitorUp)
            case .fan:
                if boss.fanDisabled {
                    FBAudio.shared.playSFX("sfxError")
                    say("Fan offline")
                } else {
                    FBAudio.shared.playSFX("sfxBump")
                    state.fan.toggle()
                    if state.fan {
                        FBAudio.shared.playLoopedSFX("sfxFan")
                        fanLoopActive = true
                    } else {
                        FBAudio.shared.stopSFX("sfxFan")
                        fanLoopActive = false
                    }
                    say(state.fan ? "Fan on" : "Fan off")
                }
            case .turnAround:
                state.turnedAround.toggle()
                if state.turnedAround { setCamUp(false) }
            case .mask:
                maskDown.toggle()
                state.maskDown = maskDown
                FBAudio.shared.playSFX(maskDown ? "sfxMaskOn" : "sfxMaskOff")
                say(maskDown ? "Mask on" : "Mask off")
            case .flashlight:
                if state.flashlightDisabled > 0 {
                    FBAudio.shared.playSFX("sfxError")
                    say("Flashlight jammed")
                } else {
                    flashlight.toggle()
                    FBAudio.shared.playSFX(flashlight ? "sfxFlashlightOn" : "sfxFlashlightOff")
                    say(flashlight ? "Flashlight on" : "Flashlight off")
                }
            case .lure:
                moveAudioLure()
            case .heater:
                // 2.2.3 oCamButtonSpecial_Step_0: click plays sfxClick + loops sfxHeater while held.
                // Native simplification: toggle (no hold), but loop/sound match.
                state.heater.toggle()
                FBAudio.shared.playSFX("sfxClick")
                if state.heater {
                    FBAudio.shared.playLoopedSFX("sfxHeater")
                } else {
                    FBAudio.shared.stopSFX("sfxHeater")
                }
                say(state.heater ? "Heater on" : "Heater off")
            case .shock:
                // 2.2.3 oCamButtonSpecial_Step_0: available shock plays sfxClick+sfxZap, else sfxError.
                let turnaroundAccessible = state.turnedAround && !state.camUp && !state.panelUp
                if turnaroundAccessible && bon.handleShock(turnaroundAccessible: turnaroundAccessible) {
                    FBAudio.shared.playSFX("sfxClick")
                    FBAudio.shared.playSFX("sfxZap")
                    say("Controlled shock")
                } else if state.camUp && extended.controlledShock(gmlCam: state.cam + 1) {
                    FBAudio.shared.playSFX("sfxClick")
                    FBAudio.shared.playSFX("sfxZap")
                    say("Controlled shock")
                } else if !state.camUp && !turnaroundAccessible {
                    FBAudio.shared.playSFX("sfxError")
                    say("Monitor required")
                } else {
                    FBAudio.shared.playSFX("sfxError")
                    say("No shock target")
                }
            case .wetFloor:
                reagent.toggleWetFloorSide()
                say(reagent.wetFloorSide < 0 ? "Wet floor left" : "Wet floor right")
            case .scraptrapPanel:
                scraptrap.togglePanel()
                say(scraptrap.tabletUp ? "Panel up" : "Panel down")
            case .scraptrapTask:
                if scraptrap.tabletUp && scraptrap.taskRunning == nil {
                    scraptrap.startNextTask()
                    say("Task started")
                }
            case .glamrockTopping:
                if glamrockChica.hungry && glamrockChica.active {
                    glamrockChica.addNextTopping()
                    say("Topping added")
                }
            case .glamrockSubmit:
                if glamrockChica.hungry && glamrockChica.active {
                    glamrockChica.submitPizza()
                    say(glamrockChica.satisfied ? "Chica satisfied" : "Chica unhappy")
                }
            case .springBonnieBall:
                if state.camUp, springBonnie.isActive {
                    springBonnie.collectNextBall(currentCam: state.cam + 1)
                    say("Ball collected")
                }
            case .springBonnieThrow:
                if springBonnie.isActive {
                    springBonnie.throwBall(turnaroundAccessible: state.turnedAround && !state.camUp && !state.panelUp)
                    say(springBonnie.ballz >= 0 ? "Ball thrown" : "No balls")
                }
            case .jackieCrank:
                if jackie.isActive {
                    jackie.applyCrank(1.0)
                    jackie.releaseCrank()
                    say("Cranked")
                }
            case .blankPaper:
                if blank.isActive {
                    blank.openPaper(turnaroundAccessible: state.turnedAround && !state.camUp && !state.panelUp)
                    say("Paper up")
                }
            case .blankSubmit:
                if blank.paperUp {
                    blank.submitPage(score: 50)
                    say(blank.rated ? "Blank rated" : "Page submitted")
                }
            case .archieMachine:
                if archie.isActive {
                    archie.openMachine(turnaroundAccessible: state.turnedAround && !state.camUp && !state.panelUp)
                    say("Archie up")
                }
            case .archieGuess:
                if archie.tabletUp, !archie.sorterArray.isEmpty {
                    let id = archie.sorterArray[archie.guesses.count % archie.sorterArray.count]
                    archie.makeGuess(id)
                    say(archie.wonGame ? "Correct" : "Guess recorded")
                }
            case .orvilleCard:
                if orville.pickACard, !orville.cards.isEmpty {
                    orville.pickCard(at: 0)
                    say(orville.cardDisappear ? "Orville correct" : "Orville wrong")
                }
            }
        case .primary:
            if boss.isBossNight && bossPanelUp {
                startBossMinigame()
            } else {
                setCamUp(!monitorUp)
            }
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

    private func clockString(_ seconds: Double) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    /// oVentButton: left click moves the primary lure; R.A.S.C. (upgrade 63)
    /// also exposes the alternate lure used by the vent group.
    private func moveAudioLure() {
        let nextX = state.audioLure.x >= 2 ? -2 : state.audioLure.x + 1
        state.audioLure = (nextX, -1)
        if state.hasUpgrade(63) {
            state.audioLureAlt = (nextX >= 0 ? -2 : 2, -1)
        }
        say("Lure \(nextX)")
    }

    private func setCamUp(_ up: Bool) {
        // Boss routes use the office monitor/tablet frame as their content panel
        // instead of the camera feed.
        if boss.isBossNight {
            guard bossPanelUp != up else { return }
            bossPanelUp = up
            say(up ? "\(boss.title) panel up" : "Panel down")
            return
        }
        guard state.camUp != up else { return }
        state.camUp = up
        FBAudio.shared.playSFX("sfxMonitor")
        if up { objective.onCameraFlipUp() }
        if !up, state.heater {
            // 2.2.3 oCamButtonSpecial_Step_0: heater stops when monitor not held/up.
            state.heater = false
            FBAudio.shared.stopSFX("sfxHeater")
        }
        ai.monitorDidChange(up: up, maskDown: maskDown)
        say(up ? "Monitor up" : "Monitor down")
    }

    /// Effective monitor state; boss routes use the route panel instead.
    private var monitorUp: Bool {
        boss.isBossNight ? bossPanelUp : state.camUp
    }

    private func cycleCamera(_ delta: Int) {
        let count = FBCamera.allCases.count
        let old = state.cam
        state.cam = (state.cam + delta + count) % count
        // oCamButton_Step_0 stores the newly selected cam in SavedCam, which
        // oCamera_Step_0 restores when the monitor goes down. Mangle therefore
        // only skips the camera the player was watching when it picks a spot.
        state.savedCam = state.cam + 1
        if state.cam != old {
            FBAudio.shared.playSFX("sfxCamSwitch")
        }
        let feed = FBCamera(rawValue: state.cam) ?? .showStage
        say("CAM \(state.cam + 1) \(feed.title)")
    }

    /// oPhantoms_Step_0 forces the monitor down when Aggro reaches 1.
    private func forceMonitorDown() {
        let wasUp = boss.isBossNight ? bossPanelUp : state.camUp
        if boss.isBossNight {
            bossPanelUp = false
        } else {
            state.camUp = false
        }
        if wasUp { FBAudio.shared.playSFX("sfxMonitor") } // 2.2.3 monitor toggle cue
        if state.heater {
            state.heater = false
            FBAudio.shared.stopSFX("sfxHeater")
        }
        if !boss.isBossNight { ai.monitorDidChange(up: false, maskDown: maskDown) }
        say("MONITOR LOST")
    }

    private func triggerJumpscare(_ id: Int) {
        // Managers can keep requesting a jumpscare while their state lingers
        // (oSpringtrap stays in "Kill"). Keep the first request so the 1.2 s
        // animation is not restarted every frame, then freeze the office.
        guard !gameOver else { return }
        gameOver = true
        jumpscareID = id
        jumpscareTimer = 1.2
        gameOverEndTimer = 1.5
        FBAudio.shared.stopSFX("sfxAmbience")
        if let sfx = FBAudio.jumpscareSoundID(for: id) {
            FBAudio.shared.playSFX(sfx)
        }
    }

    /// Route boss content hand-off. The minigame itself runs in its own scene,
    /// but the office owns the panel that launches it and the phase result.
    private func drawBossPanel(surface: CGRect, context: CGContext) {
        let rect = zones[.monitor]!
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.88),
                        rect: viewRect(rect, surface: surface), context: context)
        text(boss.title, at: CGPoint(x: rect.origin.x + 8, y: rect.origin.y + 8),
             size: 13, color: UIColor(red: 1, green: 0.65, blue: 0.25, alpha: 1),
             surface: surface, context: context)
        let phase = max(1, state.bossPhase)
        let phaseCount = max(1, FBBossMinigameRules.phases(for: boss.mode))
        text("PHASE \(phase)/\(phaseCount)",
             at: CGPoint(x: rect.origin.x + 8, y: rect.origin.y + 30),
             size: 10, color: .white, surface: surface, context: context)
        text(boss.clockFrozen ? "TIME FROZEN" : "TIME RUNNING",
             at: CGPoint(x: rect.origin.x + 8, y: rect.origin.y + 46),
             size: 9, color: UIColor(white: 0.7, alpha: 1),
             surface: surface, context: context)
        if !bossResultNote.isEmpty {
            text(bossResultNote,
                 at: CGPoint(x: rect.origin.x + 8, y: rect.origin.y + 62),
                 size: 9, color: UIColor(white: 0.75, alpha: 1),
                 surface: surface, context: context)
        }
        let start = bossStartRect
        FBRenderer.fill(UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 1),
                        rect: viewRect(start, surface: surface), context: context)
        text("ENTER", at: CGPoint(x: start.origin.x + 8, y: start.origin.y + 3),
             size: 9, color: .black, surface: surface, context: context)
    }

    private var bossStartRect: CGRect {
        let rect = zones[.monitor] ?? .zero
        return CGRect(x: rect.minX + 8, y: rect.maxY - 24,
                      width: rect.width - 16, height: 18)
    }

    private func startBossMinigame() {
        guard !bossCompleted else { return }
        say("Entering \(boss.title)")
        onBossMinigame?(boss.mode)
    }

    func applyBossResult(_ result: FBBossResult) {
        guard boss.isBossNight, !gameOver else { return }
        bossResultNote = result.detail
        if result.success {
            state.bossPhase += 1
            state.tokens += max(0, result.score / 100)
            brightness = boss.brightness(forPhase: state.bossPhase)
            let needed = FBBossMinigameRules.phases(for: boss.mode)
            if state.bossPhase >= needed {
                bossCompleted = true
                state.progress = 0
                routeCompleteTimer = 2
                say("ROUTE COMPLETE")
            } else {
                say("PHASE \(state.bossPhase) CLEAR")
            }
        } else {
            triggerJumpscare(0)
        }
    }

    private func drawBossComplete(surface: CGRect, context: CGContext) {
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.72), rect: surface, context: context)
        text("ROUTE COMPLETE", at: CGPoint(x: 214, y: 150), size: 22,
             color: UIColor(red: 0.45, green: 0.9, blue: 0.5, alpha: 1),
             surface: surface, context: context)
        text(boss.title, at: CGPoint(x: 270, y: 182), size: 12,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)
    }

    private func drawShockButton(surface: CGRect, context: CGContext) {
        let rect = zones[.shock] ?? CGRect(x: 250, y: 210, width: 140, height: 24)
        FBRenderer.fill(UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 1),
                        rect: viewRect(rect, surface: surface), context: context)
        text("CONTROLLED SHOCK", at: CGPoint(x: rect.origin.x + 12, y: rect.origin.y + 5),
             size: 9, color: .black, surface: surface, context: context)
    }

    private func drawScraptrapPanel(surface: CGRect, context: CGContext) {
        guard scraptrap.isActive, scraptrap.tabletUp, state.turnedAround else { return }
        let panel = CGRect(x: 220, y: 270, width: 200, height: 80)
        FBRenderer.fill(UIColor(white: 0.12, alpha: 0.95), rect: viewRect(panel, surface: surface), context: context)
        FBRenderer.stroke(UIColor(red: 0.6, green: 0.7, blue: 0.9, alpha: 1), rect: viewRect(panel, surface: surface), context: context)
        let tasksLeft = scraptrap.tasks.count
        let running = scraptrap.taskRunning != nil ? String(format: " %.0f%%", scraptrap.taskProgress) : ""
        text("SCRAPTRAP \(tasksLeft)\(running)", at: CGPoint(x: panel.minX + 8, y: panel.minY + 8), size: 10, color: .white, surface: surface, context: context)
        if let first = scraptrap.tasks.first, let rect = zones[.scraptrapTask] {
            FBRenderer.fill(UIColor(red: 0.3, green: 0.4, blue: 0.55, alpha: 1), rect: viewRect(rect, surface: surface), context: context)
            let title = String(first.title.prefix(18))
            text(title, at: CGPoint(x: rect.minX + 4, y: rect.minY + 7), size: 9, color: .white, surface: surface, context: context)
        }
    }

    private func drawGlamrockChicaPanel(surface: CGRect, context: CGContext) {
        guard glamrockChica.isActive, glamrockChica.hungry, state.turnedAround, !state.camUp else { return }
        let panel = CGRect(x: 220, y: 250, width: 200, height: 100)
        FBRenderer.fill(UIColor(white: 0.1, alpha: 0.94), rect: viewRect(panel, surface: surface), context: context)
        FBRenderer.stroke(UIColor(red: 1.0, green: 0.5, blue: 0.3, alpha: 1), rect: viewRect(panel, surface: surface), context: context)
        let req = glamrockChica.requestedToppings.map(String.init).joined(separator: ",")
        let sel = glamrockChica.selectedToppings.map(String.init).joined(separator: ",")
        text("CHICA \(req)", at: CGPoint(x: panel.minX + 8, y: panel.minY + 8), size: 10, color: .white, surface: surface, context: context)
        text("SEL \(sel)", at: CGPoint(x: panel.minX + 8, y: panel.minY + 22), size: 10, color: .yellow, surface: surface, context: context)
        if let r = zones[.glamrockTopping] { FBRenderer.fill(UIColor(red: 0.4, green: 0.5, blue: 0.3, alpha: 1), rect: viewRect(r, surface: surface), context: context); text("ADD", at: CGPoint(x: r.minX + 55, y: r.minY + 7), size: 9, color: .white, surface: surface, context: context) }
        if let r = zones[.glamrockSubmit] { FBRenderer.fill(UIColor(red: 0.5, green: 0.3, blue: 0.2, alpha: 1), rect: viewRect(r, surface: surface), context: context); text("FEED", at: CGPoint(x: r.minX + 55, y: r.minY + 7), size: 9, color: .white, surface: surface, context: context) }
    }

    private func drawSpringBonniePanel(surface: CGRect, context: CGContext) {
        guard springBonnie.isActive, state.turnedAround, !state.camUp else { return }
        if let r = zones[.springBonnieThrow] {
            FBRenderer.fill(UIColor(red: 0.3, green: 0.5, blue: 0.7, alpha: 1), rect: viewRect(r, surface: surface), context: context)
            text("THROW \(springBonnie.ballz)", at: CGPoint(x: r.minX + 30, y: r.minY + 7), size: 9, color: .white, surface: surface, context: context)
        }
    }

    private func drawJackieLayer(surface: CGRect, context: CGContext) {
        guard jackie.isActive, !state.turnedAround else { return }
        let body = CGRect(x: 288, y: 150, width: 64, height: 100)
        FBRenderer.fill(UIColor(red: 0.8, green: 0.5, blue: 0.7, alpha: 0.75), rect: viewRect(body, surface: surface), context: context)
        text("JACKIE", at: CGPoint(x: body.minX + 8, y: body.minY + 8), size: 9, color: .white, surface: surface, context: context)
        if let r = zones[.jackieCrank] {
            FBRenderer.fill(UIColor(red: 0.5, green: 0.5, blue: 0.55, alpha: 1), rect: viewRect(r, surface: surface), context: context)
            text("CRANK", at: CGPoint(x: r.minX + 50, y: r.minY + 24), size: 10, color: .white, surface: surface, context: context)
        }
    }

    private func drawBlankArchiePanels(surface: CGRect, context: CGContext) {
        guard state.turnedAround, !state.camUp else { return }
        if blank.isActive, !blank.rated, let r = zones[.blankPaper] {
            FBRenderer.fill(UIColor(white: 0.85, alpha: 1), rect: viewRect(r, surface: surface), context: context)
            text("PAPER", at: CGPoint(x: r.minX + 50, y: r.minY + 7), size: 9, color: .black, surface: surface, context: context)
        }
        if blank.paperUp, let r = zones[.blankSubmit] {
            FBRenderer.fill(UIColor(red: 0.7, green: 0.8, blue: 1.0, alpha: 1), rect: viewRect(r, surface: surface), context: context)
            text("SUBMIT \(blank.pagesCompleted + 1)/\(blank.totalPages)", at: CGPoint(x: r.minX + 4, y: r.minY + 7), size: 9, color: .black, surface: surface, context: context)
        }
        if archie.isActive, !archie.wonGame, let r = zones[.archieMachine] {
            FBRenderer.fill(UIColor(red: 0.3, green: 0.5, blue: 0.8, alpha: 1), rect: viewRect(r, surface: surface), context: context)
            text("ARCHIE", at: CGPoint(x: r.minX + 50, y: r.minY + 7), size: 9, color: .white, surface: surface, context: context)
        }
        if archie.tabletUp, let r = zones[.archieGuess] {
            FBRenderer.fill(UIColor(red: 0.4, green: 0.4, blue: 0.5, alpha: 1), rect: viewRect(r, surface: surface), context: context)
            text("GUESS \(archie.guessesAllowed)", at: CGPoint(x: r.minX + 40, y: r.minY + 7), size: 9, color: .white, surface: surface, context: context)
        }
    }

    private func drawFiveGroup(surface: CGRect, context: CGContext) {
        guard state.turnedAround, !state.camUp else { return }
        var y: CGFloat = 240
        func line(_ s: String, _ color: UIColor) { text(s, at: CGPoint(x: 250, y: y), size: 9, color: color, surface: surface, context: context); y += 14 }
        if fiveGroup.isActive(FBFiveGroupManager.vipID) { line("VIP \(state.tokens)/\(fiveGroup.realQuota)", .yellow) }
        if fiveGroup.isActive(FBFiveGroupManager.mimicID) { line("MIMIC \(fiveGroup.mimicLives)", UIColor(red: 0.8, green: 0.4, blue: 0.9, alpha: 1)) }
        if fiveGroup.isActive(FBFiveGroupManager.sleepyMoonID) { line("MOON", .white) }
        if fiveGroup.isActive(FBFiveGroupManager.sunMoonID) { line(fiveGroup.sunOrMoon ? "SUN" : "MOON", .white) }
        if fiveGroup.isActive(FBFiveGroupManager.vladClaraID) { line("TV", .white) }
    }

    private func drawCaptainCobaltLayer(surface: CGRect, context: CGContext) {
        guard captainCobalt.isActive, !state.turnedAround, !state.camUp else { return }
        for p in captainCobalt.puppets {
            let x: CGFloat = p.side < 0 ? 120 : 520
            let r = CGRect(x: x - 24, y: 196, width: 48, height: 72)
            let color = p.flashed ? UIColor(red: 0.8, green: 0.8, blue: 1.0, alpha: 0.5) : UIColor(red: 0.2, green: 0.4, blue: 0.7, alpha: 0.75)
            FBRenderer.fill(color, rect: viewRect(r, surface: surface), context: context)
            text("CC", at: CGPoint(x: r.minX + 14, y: r.minY + 8), size: 9, color: .white, surface: surface, context: context)
            if p.flashMeter > 0 {
                let bar = CGRect(x: r.minX + 6, y: r.maxY - 10, width: CGFloat(min(1, p.flashMeter)) * 36, height: 5)
                FBRenderer.fill(UIColor.yellow, rect: viewRect(bar, surface: surface), context: context)
            }
        }
    }

    private func drawReagentLayer(surface: CGRect, context: CGContext) {
        guard reagent.isVisible, !state.turnedAround else { return }
        // Wet floor control (simplified no-drag WetFloorBot).
        if let rect = zones[.wetFloor] {
            FBRenderer.fill(UIColor(red: 0.9, green: 0.8, blue: 0.2, alpha: 0.85),
                            rect: viewRect(rect, surface: surface), context: context)
            let label = reagent.wetFloorSide < 0 ? "WET L" : "WET R"
            text(label, at: CGPoint(x: rect.minX + 6, y: rect.minY + 10), size: 9, color: .black, surface: surface, context: context)
        }
        if reagent.inHallway, !state.camUp {
            let s = reagent.hallwaySide
            let x: CGFloat = s < 0 ? 90 : 490
            let r = CGRect(x: x, y: 210, width: 50, height: 40)
            FBRenderer.fill(UIColor(red: 0.6, green: 0.9, blue: 0.4, alpha: 0.6), rect: viewRect(r, surface: surface), context: context)
            text("REAGENT", at: CGPoint(x: x + 4, y: 222), size: 8, color: .black, surface: surface, context: context)
        }
    }

    private func drawBonLayer(surface: CGRect, context: CGContext) {
        guard bon.isVisible, !state.turnedAround else { return }
        let base = CGRect(x: 18, y: 118, width: 58, height: 120)
        let fill = bon.activated
            ? UIColor(red: 0.35, green: 0.12, blue: 0.12, alpha: 0.85)
            : UIColor(white: 0.18, alpha: 0.75)
        FBRenderer.fill(fill, rect: viewRect(base, surface: surface), context: context)
        FBRenderer.stroke(UIColor(white: 0.7, alpha: 0.9), rect: viewRect(base, surface: surface), context: context)
        text("BON", at: CGPoint(x: base.minX + 14, y: base.minY + 8), size: 10, color: .white, surface: surface, context: context)
        let barBg = CGRect(x: base.minX + 8, y: base.maxY - 18, width: 42, height: 6)
        FBRenderer.fill(UIColor(white: 0.1, alpha: 1), rect: viewRect(barBg, surface: surface), context: context)
        let w = CGFloat(bon.aggroDisplay) * barBg.width
        let bar = CGRect(x: barBg.minX, y: barBg.minY, width: w, height: barBg.height)
        let barColor = bon.activated ? UIColor.red : UIColor(red: 0.4, green: 0.8, blue: 1.0, alpha: 1)
        FBRenderer.fill(barColor, rect: viewRect(bar, surface: surface), context: context)
    }

    private func drawRodneyLayer(surface: CGRect, context: CGContext) {
        guard objective.rodneyActive else { return }
        let r = objective.rodney
        let bodyX = 642.0
        let bodyY = 360.0 + sin((r.frame + 30) * .pi / 180) * 2 + r.bounceOffset + r.yOffset
        let bodyAngle = 0.0
        let neckX = bodyX + (-22.0) * cos(bodyAngle * .pi / 180) - (-12.0) * sin(bodyAngle * .pi / 180)
        let neckY = bodyY + (-22.0) * sin(bodyAngle * .pi / 180) + (-12.0) * cos(bodyAngle * .pi / 180)
        let neckAngle = (sin(r.frame * .pi / 180) * 5 + 8) * (1 - r.position) + (sin(r.frame * .pi / 180) * 3) * r.position + r.bounceOffset
        let headX = neckX + (-46.0) * cos(neckAngle * .pi / 180) - (-53.0) * sin(neckAngle * .pi / 180)
        let headY = neckY + (-46.0) * sin(neckAngle * .pi / 180) + (-53.0) * cos(neckAngle * .pi / 180)
        let headSize = 1.0 + (r.bounceOffset / 20.0)

        func drawPart(_ set: String, index: Int, x: Double, y: Double, w: Double, h: Double) {
            let rect = CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)
            image(set, index: index, at: rect, surface: surface, context: context)
        }
        drawPart("rodneyBody", index: 0, x: bodyX, y: bodyY, w: 90, h: 90)
        drawPart("rodneyNeck", index: 0, x: neckX, y: neckY, w: 60, h: 60)
        let hs = max(0.4, headSize)
        drawPart("rodneyHead", index: objective.rodneyHeadImage, x: headX, y: headY, w: 70 / hs, h: 70 * hs)
    }

    private func drawSpecialThreatLayer(surface: CGRect, context: CGContext) {
        if special.yenndoVisible {
            let rect = CGRect(x: 430, y: 120, width: 90, height: 140)
            image("yenndoOffice", index: special.yenndoImageIndex, at: rect, surface: surface, context: context)
        }
        if special.bonnetVisible {
            let r = special.bonnetRect
            image("bonnet", index: 0, at: r, surface: surface, context: context)
        }
    }

    private func drawPopupThreatLayer(surface: CGRect, context: CGContext) {
        if popup.dreadbearActive, !state.camUp {
            let center = CGRect(x: 260, y: 90, width: 120, height: 140)
            FBRenderer.fill(UIColor(red: 0.35, green: 0.2, blue: 0.1, alpha: 0.85),
                            rect: viewRect(center, surface: surface), context: context)
            text("DREADBEAR", at: CGPoint(x: 286, y: 148), size: 10,
                 color: UIColor(red: 1.0, green: 0.85, blue: 0.4, alpha: 1),
                 surface: surface, context: context)
            if popup.dreadbearBubbleVisible {
                let want = popup.dreadbearDesiredCandy == 0 ? "LEFT CANDY" : "RIGHT CANDY"
                text(want, at: CGPoint(x: 282, y: 164), size: 9,
                     color: .white, surface: surface, context: context)
            }
            let leftBowl = CGRect(x: 170, y: 250, width: 70, height: 40)
            let rightBowl = CGRect(x: 400, y: 250, width: 70, height: 40)
            FBRenderer.fill(UIColor(red: 0.8, green: 0.2, blue: 0.2, alpha: 0.7),
                            rect: viewRect(leftBowl, surface: surface), context: context)
            FBRenderer.fill(UIColor(red: 0.2, green: 0.5, blue: 0.9, alpha: 0.7),
                            rect: viewRect(rightBowl, surface: surface), context: context)
            text("CANDY L", at: CGPoint(x: 182, y: 262), size: 8, color: .white, surface: surface, context: context)
            text("CANDY R", at: CGPoint(x: 412, y: 262), size: 8, color: .white, surface: surface, context: context)
        }
        if extraWindow.roxyActive, !state.camUp {
            let r = CGRect(x: 275, y: 110, width: 90, height: 120)
            FBRenderer.fill(UIColor(red: 0.4, green: 0.4, blue: 0.45, alpha: 0.75),
                            rect: viewRect(r, surface: surface), context: context)
            text("ROXY", at: CGPoint(x: 302, y: 160), size: 11, color: .white, surface: surface, context: context)
            text("LOOK AT HER", at: CGPoint(x: 284, y: 174), size: 8,
                 color: UIColor(red: 1, green: 0.7, blue: 0.7, alpha: 1), surface: surface, context: context)
        }
        if extraWindow.montyActive, !state.camUp {
            let r = CGRect(x: 275, y: 110, width: 90, height: 120)
            FBRenderer.fill(UIColor(red: 0.2, green: 0.45, blue: 0.2, alpha: 0.75),
                            rect: viewRect(r, surface: surface), context: context)
            text("MONTY", at: CGPoint(x: 298, y: 160), size: 11, color: .white, surface: surface, context: context)
            text("FLASH GOGGLES", at: CGPoint(x: 280, y: 174), size: 8,
                 color: UIColor(red: 0.7, green: 1, blue: 0.7, alpha: 1), surface: surface, context: context)
        }
        if hallway.bigTopActive, !state.camUp {
            let side = hallway.bigTop.side
            let x: CGFloat = side < 0 ? 40 : 520
            let r = CGRect(x: x, y: 180, width: 80, height: 100)
            FBRenderer.fill(UIColor(red: 0.5, green: 0.1, blue: 0.5, alpha: 0.7),
                            rect: viewRect(r, surface: surface), context: context)
            text("BIG TOP", at: CGPoint(x: x + 8, y: 220), size: 10, color: .white, surface: surface, context: context)
            text("PRESS DOOR", at: CGPoint(x: x + 4, y: 234), size: 8, color: .yellow, surface: surface, context: context)
        }
        if glamrock.isVisible, !state.camUp {
            let s = glamrock.doorSide
            let x: CGFloat = s < 0 ? 120 : 440
            let r = CGRect(x: x, y: 170, width: 80, height: 110)
            let color = glamrock.functionallyHit
                ? UIColor(red: 0.8, green: 0.2, blue: 0.1, alpha: 0.75)
                : UIColor(red: 0.95, green: 0.55, blue: 0.15, alpha: 0.65)
            FBRenderer.fill(color, rect: viewRect(r, surface: surface), context: context)
            text("G.FREDDY", at: CGPoint(x: x + 6, y: 210), size: 9, color: .white, surface: surface, context: context)
            let hint = glamrock.functionallyHit ? "GREGORY!" : (glamrock.leaningIn ? "DON'T CLOSE" : "APPROACH")
            text(hint, at: CGPoint(x: x + 4, y: 224), size: 8, color: .yellow, surface: surface, context: context)
        }
    }

    private func drawCircusLayer(surface: CGRect, context: CGContext) {
        if circus.isActive {
            text("CIRCUS THREAT", at: CGPoint(x: 470, y: 212), size: 9,
                 color: UIColor(red: 0.95, green: 0.8, blue: 0.25, alpha: 1),
                 surface: surface, context: context)
        }
    }

    private func drawWindowThreatLayer(surface: CGRect, context: CGContext) {
        if windowThreats.isActive {
            text("WINDOW THREAT", at: CGPoint(x: 470, y: 200), size: 9,
                 color: UIColor(red: 0.9, green: 0.4, blue: 0.8, alpha: 1),
                 surface: surface, context: context)
        }
        let rect = windowThreats.mrHugsHitRect
        if windowThreats.mrHugsHitRect != .zero {
            FBRenderer.fill(UIColor(red: 0.8, green: 0.2, blue: 0.9, alpha: 0.35),
                            rect: viewRect(rect, surface: surface), context: context)
        }
    }

    /// oWitheredFreddy draws on the "Behind_Wall" layer and oShadowFreddy
    /// paints its silhouette in front of the wall. Both go under the doors.
    private func drawWitheredBackLayer(surface: CGRect, context: CGContext) {
        draw(parts: withered.freddyParts, surface: surface, context: context)

        if withered.shadowVisible {
            FBRenderer.draw(
                FBAssets.shared.frame(set: "shadowFreddy", index: 0),
                in: viewRect(withered.shadowRect, surface: surface),
                alpha: withered.shadowAlpha,
                context: context
            )
        }
    }

    /// oCupcake, oWitheredBonnie and oRWQFSFASXC all draw in front of the wall.
    private func drawWitheredFrontLayer(surface: CGRect, context: CGContext) {
        if withered.cupcakeVisible {
            FBRenderer.draw(
                FBAssets.shared.frame(set: "officeCupcake",
                                      index: withered.cupcakeSpriteIndex),
                in: viewRect(withered.cupcakeRect, surface: surface),
                alpha: withered.cupcakeAlpha,
                context: context
            )
        }

        draw(parts: withered.bonnieParts, surface: surface, context: context)

        if withered.rwqVisible {
            FBRenderer.draw(
                FBAssets.shared.frame(set: "rwqOffice", index: withered.rwqSpriteIndex),
                in: viewRect(withered.rwqRect, surface: surface),
                alpha: withered.rwqAlpha,
                context: context
            )
        }
    }

    private func draw(parts: [FBWitheredAIManager.Part], surface: CGRect,
                      context: CGContext) {
        let assets = FBAssets.shared
        for part in parts {
            FBRenderer.draw(
                assets.frame(set: part.set, index: 0),
                in: viewRect(part.rect, surface: surface),
                alpha: part.alpha,
                flippedHorizontally: part.flipped,
                context: context
            )
        }
    }

    private func drawNightmareLayer(surface: CGRect, context: CGContext) {
        // oPlushtrap: window/door head. The GML positions are projected around
        // BaseX 1344; the 640-wide native office scales that by 640 / 1440.
        let p = nightmares.plushtrap
        if p.mode == "Window" || p.mode == "Door" || p.mode == "KILL" {
            let scale = 640.0 / 1440.0
            let baseX = 1344.0 * scale
            let px = baseX + p.x * Double(p.side) * scale
            let py = (p.mode == "Door" ? 300.0 : 250.0) + p.y * Double(p.side) * scale
            let rect = CGRect(x: CGFloat(px) - 24, y: CGFloat(py) - 24,
                              width: 48, height: 48)
            image("plushtrapHead", index: p.mode == "Door" ? 1 : 0, at: rect,
                  surface: surface, context: context)
            text("PLUSHTRAP", at: CGPoint(x: rect.minX, y: rect.minY - 12), size: 8,
                 color: UIColor(red: 0.95, green: 0.55, blue: 0.2, alpha: 1),
                 surface: surface, context: context)
        }

        // oNightmarionne: torso/head/arms in front of the office wall. The
        // projected X is 1344 + 512 * Side; Height climbs during Descend.
        let n = nightmares.nightmarionne
        if n.mode != "Idle" {
            let scale = 640.0 / 1440.0
            let torsoX = 1344.0 * scale + 512.0 * Double(n.side) * scale
            let torsoY = (448.0 + n.height) * scale
            let body = CGRect(x: CGFloat(torsoX) - 30, y: CGFloat(torsoY) - 60,
                              width: 60, height: 120)
            let alpha: CGFloat = n.mode == "Return" ? 0.6 : 1
            let assets = FBAssets.shared
            FBRenderer.draw(assets.frame(set: "nightmarionneBody", index: 0),
                            in: viewRect(body, surface: surface), alpha: alpha,
                            context: context)
            let head = CGRect(x: body.midX - 26, y: body.minY - 46, width: 52, height: 52)
            let headIndex = n.lookedAt ? 2 : n.headState
            FBRenderer.draw(assets.frame(set: "nightmarionneHead", index: headIndex),
                            in: viewRect(head, surface: surface), alpha: alpha,
                            context: context)
            for armSide in [-1.0, 1.0] {
                let arm = CGRect(x: body.midX + CGFloat(armSide) * 40 - 14,
                                 y: body.minY + 24, width: 28, height: 78)
                FBRenderer.draw(assets.frame(set: "nightmarionneArm",
                                             index: armSide < 0 ? 0 : 1),
                                in: viewRect(arm, surface: surface), alpha: alpha,
                                context: context)
            }
        }
    }

    private func drawRemainingOfficeLayer(surface: CGRect, context: CGContext) {
        if remaining.moltenAttacking {
            let side = remaining.moltenSide
            let x: CGFloat = side < 0 ? 80 : 500
            text("MOLTEN", at: CGPoint(x: x, y: 250), size: 12,
                 color: UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 1),
                 surface: surface, context: context)
        }
        if remaining.twistedInOffice {
            let rect = remaining.twistedDiscRect
            FBRenderer.fill(UIColor(red: 0.8, green: 0.2, blue: 0.9, alpha: 0.8),
                            rect: viewRect(rect, surface: surface), context: context)
            text("DISC", at: CGPoint(x: rect.origin.x + 14, y: rect.origin.y + 22),
                 size: 10, color: .white, surface: surface, context: context)
        }
    }

    /// Office-side bits of the camera-puzzle group: Mangle's sticky note
    /// (`oMangle_Create_0`) and Music Man's spring head (`oMusicMan_Step_0`).
    private func drawCameraPuzzleOfficeLayer(surface: CGRect, context: CGContext) {
        if let m = camera.mangle, m.currentCam > 0 {
            let note = CGRect(x: 452, y: 214, width: 34, height: 34)
            image("stickyNote", index: m.currentCam, at: note,
                  surface: surface, context: context)
        }
        if let mm = camera.musicMan {
            // oMusicMan_Step_0 pins the head to HeadX 1344, HeadY 448 +
            // HeadYOffset. The projected office is about 1440 wide, so the
            // native 640-wide surface scales it by 640 / 1440.
            let scale = 640.0 / 1440.0
            let headY = (448 + mm.headOffset) * scale
            let head = CGRect(x: 1344 * scale - 26, y: headY - 26,
                              width: 52, height: 52)
            image("musicManHead", index: 0, at: head,
                  surface: surface, context: context)
        }
    }

    private func drawCameraView(surface: CGRect, context: CGContext) {
        let rect = zones[.monitor]!
        // Name this local `feed` so it does not shadow the FBCameraManager
        // property used by drawPuzzleActors below.
        let feed = FBCamera(rawValue: state.cam) ?? .showStage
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

        drawPuzzleActors(rect: rect, surface: surface, context: context)

        if reagent.isVisible && reagent.reagentCamera == state.cam + 1 {
            let marker = rect.insetBy(dx: rect.width * 0.3, dy: rect.height * 0.3)
            FBRenderer.fill(UIColor(red: 0.6, green: 0.9, blue: 0.4, alpha: 0.7),
                            rect: viewRect(marker, surface: surface), context: context)
            text("REAGENT", at: CGPoint(x: marker.minX + 4, y: marker.minY + 8), size: 9,
                 color: .black, surface: surface, context: context)
        }

        if springBonnie.isActive && !springBonnie.ballsOnCamera(state.cam + 1).isEmpty, let br = zones[.springBonnieBall] {
            FBRenderer.fill(UIColor(red: 0.4, green: 0.7, blue: 1.0, alpha: 0.8), rect: viewRect(br, surface: surface), context: context)
            text("BALL", at: CGPoint(x: br.minX + 35, y: br.minY + 24), size: 9, color: .black, surface: surface, context: context)
        }

        image("cameraUI", index: (tick / 20) % 4, at: rect,
              surface: surface, context: context)

        let header = CGRect(x: rect.origin.x, y: rect.origin.y,
                            width: rect.width, height: 18)
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.72),
                        rect: viewRect(header, surface: surface), context: context)
        text("CAM \(state.cam + 1) \(feed.title)",
             at: CGPoint(x: rect.origin.x + 6, y: rect.origin.y + 4), size: 11,
             color: .green, surface: surface, context: context)
        text("â€¹   â€º", at: CGPoint(x: rect.maxX - 28, y: rect.origin.y + 4), size: 12,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)

        var radarIcons: [(set: String, index: Int)] = []
        for id in [0, 1, 2, 3] where ai.level(for: id) > 0 {
            radarIcons.append((ai.radarSpriteSet(id), 0))
        }
        // oCamButton_Draw_0 radar entries for the camera-puzzle group.
        if let m = camera.mangle, m.currentCam > 0 {
            radarIcons.append(("radarMangle", 0))
        }
        if let s = camera.springtrap {
            radarIcons.append(("radarSpringtrap", 0))
        }
        if let p = camera.phantoms {
            for camIndex in 1...FBCamera.allCases.count {
                guard p.currentCams.indices.contains(camIndex) else { continue }
                let value = p.currentCams[camIndex]
                guard value > 0, value <= p.amount else { continue }
                radarIcons.append(("radarPhantoms", value - 1))
            }
        }
        if nightmares.nightmareBB.active {
            radarIcons.append(("radarNightmareBB", 0))
        }
        if hallway.ralphActive && hallway.ralphCamera == state.cam + 1 {
            text("RALPH", at: CGPoint(x: rect.origin.x + 6, y: rect.maxY - 20), size: 10,
                 color: UIColor(red: 0.7, green: 0.9, blue: 1.0, alpha: 1),
                 surface: surface, context: context)
        }
        var radarX = rect.maxX - 12 - CGFloat(radarIcons.count) * 12
        for icon in radarIcons {
            image(icon.set, index: icon.index,
                  at: CGRect(x: radarX, y: rect.maxY - 18, width: 10, height: 10),
                  surface: surface, context: context)
            radarX += 12
        }

        drawVentGrid(rect: rect, surface: surface, context: context)
    }

    /// Camera sprites owned by FBCameraManager. Each mirrors the matching
    /// `draw_on_cam` call in the 2.2.2 Draw events.
    private func drawPuzzleActors(rect: CGRect, surface: CGRect, context: CGContext) {
        let gmlCam = state.cam + 1
        let inlay = rect.insetBy(dx: 14, dy: 18)

        if let m = camera.mangle, m.currentCam == gmlCam {
            image("camMangle", index: 0, at: inlay, surface: surface, context: context)
        }

        if let p = camera.phantoms, p.currentCams.indices.contains(gmlCam) {
            let phantom = p.currentCams[gmlCam]
            if phantom > 0 && phantom <= p.amount {
                // oPhantoms_Other_11: random_range(0.25, 0.5) + Aggro / 2.
                let alpha = Double.random(in: 0.25...0.5) + (p.aggro / 2)
                FBRenderer.draw(
                    FBAssets.shared.frame(set: "camPhantoms", index: phantom - 1),
                    in: viewRect(inlay, surface: surface),
                    alpha: CGFloat(max(0.1, min(1, alpha))),
                    context: context
                )
            }
        }

        if let s = camera.springtrap, s.stageCamera == gmlCam {
            image("camSpringtrap", index: min(4, max(0, s.stage)), at: inlay,
                  surface: surface, context: context)
        }

        if let box = camera.musicBox, state.cam == FBCameraManager.marionetteCamera {
            image("camMarionette", index: box.timer <= 10 ? 1 : 0, at: inlay,
                  surface: surface, context: context)
            drawMusicResetButton(rect: rect, surface: surface, context: context)
        }

        // oMarionette_WarningDrawer: the warning icon blinks on the camera list
        // while the box is under ten seconds.
        if let box = camera.musicBox, box.warning,
           state.cam != FBCameraManager.marionetteCamera {
            let icon = CGRect(x: rect.maxX - 34, y: rect.minY + 20, width: 24, height: 18)
            image("marionetteWarning", index: 1, at: icon, surface: surface, context: context)
        }

        // oNightmareBB_Other_11: head + eyes drawn on his stored camera. The
        // GML projects Height along Direction -30; the native office scales
        // the 1440-wide projection down to 640.
        let bb = nightmares.nightmareBB
        if bb.active && bb.camera == gmlCam {
            let scale = 640.0 / 1440.0
            let hx = CGFloat(bb.height * 0.5 * scale)
            let hy = CGFloat(bb.height * 0.866 * scale)
            let shake = CGFloat(max(0, bb.shakiness))
            let jitterX = CGFloat.random(in: -shake...shake)
            let jitterY = CGFloat.random(in: -shake...shake)
            let head = CGRect(x: inlay.midX - 34 + hx + jitterX,
                              y: inlay.midY - 34 + hy + jitterY,
                              width: 68, height: 68)
            image("camNightmareBB", index: 0, at: head, surface: surface, context: context)
            image("camNightmareBBEye", index: 0, at: head, surface: surface, context: context)
            text("CLICK \(max(0, bb.hitsLeft))", at: CGPoint(x: head.minX, y: head.maxY),
                 size: 8, color: UIColor(red: 0.95, green: 0.5, blue: 0.2, alpha: 1),
                 surface: surface, context: context)
        }

        // oNightmareFredbear: JawLevel = power(FredbearLevel, 1.5). The GML
        // draws the jaw over the whole camera view as heat pressure builds.
        let jaw = nightmares.fredbearJawLevel
        if jaw > 0.01 {
            let height = CGFloat(jaw) * rect.height * 0.7
            let jawRect = CGRect(x: rect.minX, y: rect.maxY - height,
                                 width: rect.width, height: height)
            FBRenderer.draw(
                FBAssets.shared.frame(set: "fredbearJaw", index: jaw > 0.5 ? 1 : 0),
                in: viewRect(jawRect, surface: surface),
                alpha: CGFloat(0.35 + 0.65 * jaw),
                context: context
            )
        }

        drawObjectiveCameraOverlays(gmlCam: gmlCam, rect: rect, inlay: inlay,
                                    surface: surface, context: context)
    }

    private func drawObjectiveCameraOverlays(gmlCam: Int, rect: CGRect, inlay: CGRect,
                                             surface: CGRect, context: CGContext) {
        // Toy Freddy (oToyFreddy_Other_11): draw on CAM 7 when active.
        if gmlCam == 7 && objective.level(for: FBScheduleObjectiveManager.toyFreddyID) > 0 {
            let tf = objective.toyFreddy
            let idx = tf.active ? 0 : 1
            image("camToyFreddy", index: idx, at: inlay, surface: surface, context: context)
            let status = tf.active ? "TF \(tf.beatenAmount)/\(tf.beatenScores.count)" : "TF OK"
            text(status, at: CGPoint(x: rect.origin.x + 6, y: rect.maxY - 20),
                 size: 9, color: UIColor(red: 0.9, green: 0.8, blue: 0.3, alpha: 1),
                 surface: surface, context: context)
        }

        // Circus Baby / Bidybabs (oBaby_Other_11, oBidybab_Other_11).
        if gmlCam == 7 && objective.circusBabyActive {
            image("camBaby", index: 0, at: inlay, surface: surface, context: context)
            let left = objective.bidybabsLeft
            text("BIDY \(left)", at: CGPoint(x: rect.maxX - 60, y: rect.maxY - 20),
                 size: 9, color: UIColor(red: 1, green: 0.6, blue: 0.8, alpha: 1),
                 surface: surface, context: context)
        }
        if objective.circusBabyActive {
            for (i, bab) in objective.circusBaby.bidybabs.enumerated() where bab.camera == gmlCam {
                let bx = inlay.origin.x + CGFloat((i % 4) * 36 + 12)
                let by = inlay.origin.y + CGFloat((i / 4) * 28 + 10)
                let marker = CGRect(x: bx, y: by, width: 24, height: 24)
                image("bidybab", index: bab.spriteIndex % 4, at: marker, surface: surface, context: context)
            }
        }

        // Malhare (oMalhare): flip countdown shown on monitor.
        if objective.malhareActive {
            let flips = objective.malhareFlipsLeft
            let color: UIColor = flips <= 3 ? .red : (flips <= 10 ? .orange : UIColor(white: 0.85, alpha: 1))
            text("FLIPS \(flips)", at: CGPoint(x: rect.maxX - 74, y: rect.origin.y + 22),
                 size: 9, color: color, surface: surface, context: context)
        }

        // Nightmare Mangle (49): vent-lure sentinel and progress.
        if special.nightmareMangleActive {
            let prog = special.nightmareMangleProgress
            let c: UIColor = prog > 0.75 ? .red : UIColor(red: 0.8, green: 0.9, blue: 1, alpha: 1)
            text(String(format: "NM %.0f%%", prog * 100), at: CGPoint(x: rect.origin.x + 6, y: rect.origin.y + 22),
                 size: 9, color: c, surface: surface, context: context)
            text("NM LURE", at: CGPoint(x: rect.maxX - 70, y: rect.maxY - 36),
                 size: 9, color: UIColor(red: 0.4, green: 1, blue: 0.8, alpha: 1),
                 surface: surface, context: context)
        }
    }

    private func drawMusicResetButton(rect: CGRect, surface: CGRect, context: CGContext) {
        guard let box = camera.musicBox else { return }
        let r = viewRect(musicResetRect, surface: surface)
        FBRenderer.fill(UIColor(red: 0.12, green: 0.2, blue: 0.14, alpha: 0.9),
                        rect: r, context: context)
        FBRenderer.stroke(UIColor(red: 0.5, green: 0.9, blue: 0.6, alpha: 1),
                          rect: r, context: context)
        let label = String(format: "RESET %.0fs", max(0, box.timer))
        text(label, at: CGPoint(x: musicResetRect.origin.x + 4,
                                y: musicResetRect.origin.y + 3),
             size: 8, color: UIColor(red: 0.6, green: 1, blue: 0.7, alpha: 1),
             surface: surface, context: context)
    }

    /// Compact view of the 5x3 vent lattice with active vent characters and the
    /// current audio-lure cell. The GameMaker original draws this on the camera
    /// tablet; the native slice uses simple blocks until the UI sprites load.
    private func drawVentGrid(rect: CGRect, surface: CGRect, context: CGContext) {
        let origin = CGPoint(x: rect.origin.x + 8, y: rect.maxY - 32)
        for row in 0..<3 {
            for column in 0..<5 {
                let x = column - 2
                let y = row - 1
                let cell = CGRect(x: origin.x + CGFloat(column) * 11,
                                  y: origin.y + CGFloat(row) * 8,
                                  width: 9, height: 6)
                var color = UIColor(red: 0.1, green: 0.16, blue: 0.12, alpha: 0.85)
                if (x, y) == state.audioLure {
                    color = UIColor(red: 0.95, green: 0.8, blue: 0.25, alpha: 0.9)
                } else if state.hasUpgrade(63) && (x, y) == state.audioLureAlt {
                    color = UIColor(red: 0.4, green: 0.8, blue: 0.95, alpha: 0.9)
                }
                if vents.actors.values.contains(where: {
                    !$0.mode.isEmpty && ($0.ventX, $0.ventY) == (x, y)
                        && vents.level(for: $0.id) > 0 && $0.mode == "Vents"
                }) {
                    color = UIColor(red: 0.95, green: 0.25, blue: 0.2, alpha: 0.95)
                }
                FBRenderer.fill(color, rect: viewRect(cell, surface: surface), context: context)
            }
        }
    }

    /// `oLaserDoor` native renderer; original sprite sheet not bundled, so uses translucent laser-field shapes.
    private func drawDJMusicManLaserDoor(surface: CGRect, context: CGContext) {
        let dj = minigameThreats.djMusicMan
        guard dj.laserDoor else { return }
        let timer = dj.laserDoorTimer
        let targetAlpha = 0.95 + sin(timer * 2) * 0.05
        let alpha: Double
        if timer < 30 {
            alpha = max(0, min(1, targetAlpha * (1 - exp(-timer / 5))))
        } else {
            alpha = targetAlpha
        }
        FBRenderer.fill(UIColor(red: 0.55, green: 0.75, blue: 1.0, alpha: alpha * 0.18),
                        rect: viewRect(CGRect(x: 0, y: 0, width: 640, height: 360), surface: surface),
                        context: context)
        FBRenderer.stroke(UIColor(red: 0.7, green: 0.9, blue: 1.0, alpha: alpha * 0.45),
                          rect: viewRect(CGRect(x: 8, y: 8, width: 624, height: 344), surface: surface),
                          context: context)
    }

    /// Native physical-hands rendering for DJMM `HandL` / `HandR`, using curated `sDJMusicMan_Hand`.
    private func drawDJMusicManPhysicalHands(surface: CGRect, context: CGContext) {
        let dj = minigameThreats.djMusicMan
        let renderingStages = ["Lower", "Upward", "Settle", "Attacking", "Remove"]
        guard renderingStages.contains(dj.handStage) || dj.occupied.contains(true) else { return }
        let scale = max(0.05, min(1.2, dj.size))
        let stretch = max(0.1, min(3.0, dj.yStretch))
        let handW: CGFloat = max(8, 34 * CGFloat(scale) / CGFloat(stretch))
        let handH: CGFloat = max(8, 52 * CGFloat(scale) * CGFloat(stretch))
        let handY: CGFloat = 300 - CGFloat(dj.yOffset) * 0.15 - (handH / 2)
        let leftX: CGFloat = 0
        let rightX: CGFloat = 640 - handW
        let left = CGRect(x: leftX, y: handY, width: handW, height: handH)
        let right = CGRect(x: rightX, y: handY, width: handW, height: handH)
        let handFrame = (dj.handStage == "Settle" || dj.handStage == "Attacking") ? 1 : 0
        let handImage = FBAssets.shared.frame(set: "djMusicManHand", index: handFrame)
        let alpha = max(0.2, min(1.0, scale))
        // Original `image_xscale`/`image_yscale` are simplified to native rect scaling; right hand mirrors X.
        FBRenderer.draw(handImage, in: viewRect(left, surface: surface), alpha: CGFloat(alpha),
                        flippedHorizontally: false, context: context)
        FBRenderer.draw(handImage, in: viewRect(right, surface: surface), alpha: CGFloat(alpha),
                        flippedHorizontally: true, context: context)
        // `oDJMusicMan_Head_Step_0`: `image_index`, `image_angle`, `x`, `y`, `sDJMusicMan_Head`.
        let headFrame: Int
        if dj.success != 0 {
            headFrame = dj.success > 0 ? 3 : 4
        } else if dj.turnDir == 0 {
            headFrame = 0
        } else {
            headFrame = dj.turnDir < 0 ? 1 : 2
        }
        let headImage = FBAssets.shared.frame(set: "djMusicManHead", index: headFrame)
        let headRect = CGRect(x: 268, y: 82, width: 104, height: 104)
        let renderedHeadRect = viewRect(headRect, surface: surface)
        let angleOffsetDirection = Double(dj.angleOffsetDirection)
        let angleLerpBase = 45.0 * angleOffsetDirection
        let angleLerped = angleLerpBase + (0.0 - angleLerpBase) * dj.headPos
        let headAngleDegrees = -(angleLerped + dj.turn + dj.angleOffset)
        let headAngleRadians = CGFloat(headAngleDegrees * .pi / 180.0)
        let headX = renderedHeadRect.midX
        let headY = renderedHeadRect.midY
        let headW = renderedHeadRect.width
        let headH = renderedHeadRect.height
        context.saveGState()
        context.translateBy(x: headX, y: headY)
        context.rotate(by: headAngleRadians)
        context.interpolationQuality = .none
        headImage.draw(in: CGRect(x: -headW / 2, y: -headH / 2, width: headW, height: headH))
        context.restoreGState()
    }

    /// Vent eyes from oVentParent_Step_0: one shared 8-frame sprite, selected
    /// by character ID and faded by EyeDegree on either side of the office.
    private func drawVentEyes(surface: CGRect, context: CGContext) {
        for actor in vents.actors.values {
            guard actor.mode == "Office" || actor.mode == "InOffice",
                  let config = vents.config(for: actor.id) else { continue }
            let x: CGFloat = config.id == 15 || config.id == 32 ? 240
                : (actor.faceSide < 0 ? 88 : 474)
            let rect = CGRect(x: x, y: 118, width: 78, height: 46)
            let image = FBAssets.shared.frame(set: "ventEyes", index: config.eyeIndex)
            FBRenderer.draw(image, in: viewRect(rect, surface: surface),
                            alpha: CGFloat(max(0, min(1, actor.eyeDegree))),
                            context: context)
        }
    }

    /// Front-window layer for the first flashlight wave. The GameMaker original
    /// uses projected 3D coordinates; the native slice uses a fixed window rect.
    private func drawWindowView(surface: CGRect, context: CGContext) {
        let windowRect = CGRect(x: 248, y: 52, width: 144, height: 72)
        FBRenderer.fill(UIColor.black.withAlphaComponent(0.55),
                        rect: viewRect(windowRect, surface: surface), context: context)

        if let endo = windows.actors[5],
           endo.mode != "Down" && endo.mode != "Reset" {
            let index = max(0, min(3, Int(endo.spriteFrame)))
            image("endoWindow", index: index, at: windowRect,
                  surface: surface, context: context)
        }

        if state.windowOccupant == 13, let foxy = windows.actors[13] {
            let body = CGRect(x: 270, y: 78, width: 100, height: 46)
            let head = CGRect(x: 286, y: 56, width: 68, height: 40)
            let arm = CGRect(x: 248 + CGFloat(foxy.armX / 8),
                             y: 66 + CGFloat(foxy.armY / 12),
                             width: 66, height: 34)
            image("foxyBody", index: 0, at: body, surface: surface, context: context)
            let headIndex = foxy.mode == "Die" ? 3 : (foxy.mode == "Clench" ? 2 : 1)
            image("foxyHead", index: min(3, headIndex), at: head,
                  surface: surface, context: context)
            image("foxyArm", index: foxy.mode == "Clench" ? 1 : 0, at: arm,
                  surface: surface, context: context)
        }

        if let jack = windows.actors[47], jack.attacking {
            let x: CGFloat = jack.side < 0 ? 96 : 474
            image("jackHead", index: 0,
                  at: CGRect(x: x, y: 134, width: 70, height: 56),
                  surface: surface, context: context)
        }
    }

    private func jumpscareSet(_ id: Int) -> String {
        switch id {
        case 5: return "jumpEndo"
        case 8: return "jumpToyChica"
        case 9: return "jumpMangle"
        case 10: return "jumpWitheredFreddy"
        case 11: return "jumpWitheredBonnie"
        case 18: return "jumpRWQ"
        case 13: return "jumpWitheredFoxy"
        case 16: return "jumpMarionette"
        case 19: return "jumpPhantoms"
        case 20: return "jumpSpringtrap"
        case 21: return "jumpPlushtrap"
        case 22: return "jumpNightmareFredbear"
        case 23: return "jumpNightmareBB"
        case 24: return "jumpNightmarionne"
        case 27: return "jumpFuntimeFreddy"
        case 28: return "jumpFuntimeFoxy"
        case 29: return "jumpBallora"
        case 35: return "jumpScrapBaby"
        case 43: return "jumpSparky"
        case 44: return "jumpCandy"
        case 48: return "jumpJackOChica"
        case 58: return "jumpMrHugs"
        case 59: return "jumpHappyFrog"
        case 51: return "jumpDeedee"
        case 53: return "jumpEnnard"
        case 57: return "jumpTrashGang"
        case 64: return "jumpGrimmFoxy"
        case 85: return "jumpIgnitedFreddy"
        case 118: return "jumpFuntimeChica"
        case 119: return "jumpFelix"
        case 120: return "jumpSalvage"
        case 62: return "jumpOrville"
        case 63: return "jumpScraptrap"
        case 66: return "jumpGlamrockFreddy"
        case 69: return "jumpGlamrockChica"
        case 74: return "jumpJackie"
        case 80: return "jumpBlank"
        case 81: return "jumpArchie"
        case 86: return "jumpSpringBonnie"
        case 84: return "jumpReagent"
        case 45: return "jumpPopgoes"
        case 70: return "jumpSunMoon"
        case 71: return "jumpMXES"
        case 72: return "jumpVIP"
        case 73: return "jumpMimic"
        case 78: return "jumpSleepyMoon"
        case 83: return "jumpVladClara"
        case 82: return "jumpBon"
        case 47: return "jumpJackOBonnie"
        case 7: return "jumpToyBonnie"
        case 12: return "jumpWitheredChica"
        case 14: return "jumpBB"
        case 33: return "jumpLefty"
        case 34: return "jumpMoltenFreddy"
        case 36: return "jumpTwistedWolf"
        case 38: return "jumpDreadbear"
        case 49: return "jumpNightmareMangle"
        case 54: return "jumpYenndo"
        case 67: return "jumpRoxy"
        case 68: return "jumpMonty"
        case 75: return "jumpBigTop"
        case 76: return "jumpCaptainCobalt"
        case 88: return "jumpRalph"
        case 60: return "jumpPigpatch"
        case 61: return "jumpNeddBear"
        case 41: return "jumpChica"
        case 50: return "jumpFreddy"
        case 87: return "jumpFuntimeFreddy"
        case 89: return "jumpFoxy"
        case 121: return "jumpNightmareFredbear"
        case 122: return "jumpWitheredFreddy"
        case 123: return "jumpBonnie"
        case 124: return "jumpChica"
        case 125: return "jumpFoxy"
        case 126: return "jumpFredbear"
        case 127: return "jumpPhonyBoss"
        case 154: return "jumpEndoChaser"
        default: return ai.jumpscareSpriteSet(id)
        }
    }

    private func drawJumpscare(surface: CGRect, context: CGContext) {
        guard let id = jumpscareID else { return }
        let set = jumpscareSet(id)
        let elapsed = max(0, 1.2 - jumpscareTimer)
        let frame = min(2, Int(elapsed * 12))
        let index: Int
        if id == FBCameraManager.phantomsID {
            // oPhantoms packs six body/head triples into one 18-frame sheet.
            let phantom = camera.phantoms?.jumpscareIndex ?? 0
            index = min(17, max(0, phantom * 3 + frame))
        } else {
            index = frame
        }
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
        if let box = camera.musicBox {
            // oMarionette_WarningDrawer: the player only sees the countdown.
            let urgency = box.timer <= 10
            let color: UIColor = urgency
                ? UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1)
                : UIColor(red: 0.55, green: 0.9, blue: 0.6, alpha: 1)
            text(String(format: "MUSIC %.0f", max(0, box.timer)),
                 at: CGPoint(x: 236, y: 19), size: 10, color: color,
                 surface: surface, context: context)
        }
        text("TEMP \(Int(state.temperature))", at: CGPoint(x: 308, y: 7), size: 11,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)
        text("N\(state.night.sortValue)", at: CGPoint(x: 400, y: 7), size: 11,
             color: UIColor(white: 0.8, alpha: 1), surface: surface, context: context)
        if officeCharacters.phoneActive {
            let r = CGRect(x: 430, y: 4, width: 80, height: 22)
            FBRenderer.fill(UIColor(red: 0.35, green: 0.15, blue: 0.15, alpha: 0.9),
                            rect: viewRect(r, surface: surface), context: context)
            text("MUTE CALL", at: CGPoint(x: 438, y: 8), size: 9,
                 color: .white, surface: surface, context: context)
        }
        if boss.isBossNight {
            let label = "\(boss.phaseTitle(max(1, state.bossPhase)))  \(clockString(state.bossTimer))"
            text(label, at: CGPoint(x: 400, y: 19), size: 9,
                 color: UIColor(red: 1, green: 0.6, blue: 0.25, alpha: 1),
                 surface: surface, context: context)
        }
        if state.flashlightDisabled > 0 || state.doorsDisabled > 0 {
            text("TOOLS OFFLINE", at: CGPoint(x: 440, y: 7), size: 10,
                 color: UIColor(red: 1, green: 0.45, blue: 0.35, alpha: 1),
                 surface: surface, context: context)
        }

        if popup.lolzhaxVisible {
            let panel = popup.lolzhaxPanelRect
            FBRenderer.fill(UIColor(white: 0.08, alpha: 0.94),
                            rect: viewRect(panel, surface: surface), context: context)
            FBRenderer.stroke(UIColor(red: 0.4, green: 1.0, blue: 0.5, alpha: 0.9),
                              rect: viewRect(panel, surface: surface), context: context)
            text("LOLZHAX - SUMMON AN ANIMATRONIC", at: CGPoint(x: panel.minX + 12, y: panel.minY + 12),
                 size: 10, color: UIColor(red: 0.5, green: 1.0, blue: 0.6, alpha: 1),
                 surface: surface, context: context)
            let list = popup.lolzhaxSummonList
            for (i, id) in list.enumerated() {
                let r = CGRect(x: panel.minX + 12 + CGFloat(i) * 52, y: panel.minY + 60, width: 44, height: 44)
                FBRenderer.fill(UIColor(white: 0.2, alpha: 1), rect: viewRect(r, surface: surface), context: context)
                text("#\(id)", at: CGPoint(x: r.minX + 8, y: r.minY + 14), size: 10, color: .white,
                     surface: surface, context: context)
            }
            let t = max(0, popup.lolzhaxTimer)
            text(String(format: "AUTO %.1fs", t), at: CGPoint(x: panel.minX + 12, y: panel.maxY - 24),
                 size: 9, color: .orange, surface: surface, context: context)
        }

        drawOverlayThreats(surface: surface, context: context)

        if messageTime > 0 {
            text(message, at: CGPoint(x: 178, y: 334), size: 12,
                 color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1),
                 surface: surface, context: context)
        }

        if timer >= progressToMake {
            text("6 AM - SURVIVED", at: CGPoint(x: 206, y: 178), size: 22,
                 color: UIColor(red: 0.4, green: 0.9, blue: 0.5, alpha: 1),
                 surface: surface, context: context)
        }
    }

    private func drawOverlayThreats(surface: CGRect, context: CGContext) {
        if overlays.frostbearVisible {
            for s in overlays.frostbearSnowflakes {
                let r = CGRect(x: s.x - 2, y: s.y - 2, width: 4, height: 4)
                FBRenderer.fill(UIColor(white: 1.0, alpha: 0.75),
                                rect: viewRect(r, surface: surface), context: context)
            }
            if overlays.frostbearWindDelta != .zero {
                text("WIND", at: CGPoint(x: 300, y: 34), size: 10,
                     color: UIColor(red: 0.7, green: 0.9, blue: 1.0, alpha: 0.9),
                     surface: surface, context: context)
            }
        }
        if overlays.whiteTigerVisible {
            let wt = overlays.whiteTiger
            let a = wt.headOffset
            let headY = 20 + (1 - a) * (-90)
            let headRect = CGRect(x: 20, y: headY, width: 60, height: 60)
            FBRenderer.fill(UIColor(white: 0.9, alpha: 0.85),
                            rect: viewRect(headRect, surface: surface), context: context)
            text("WT", at: CGPoint(x: 38, y: headY + 22), size: 12, color: .black, surface: surface, context: context)
            if wt.limbOffset > 0.1 {
                let l = wt.limbOffset
                FBRenderer.fill(UIColor(white: 0.85, alpha: 0.7),
                                rect: viewRect(CGRect(x: -40 + 80*l, y: 300, width: 60, height: 30), surface: surface), context: context)
                FBRenderer.fill(UIColor(white: 0.85, alpha: 0.7),
                                rect: viewRect(CGRect(x: 620 - 80*l, y: 300, width: 60, height: 30), surface: surface), context: context)
            }
        }
        if overlays.doofasVisible {
            let d = overlays.doofas
            let dr = CGRect(x: d.x - 16, y: d.y - 16, width: 32, height: 32)
            FBRenderer.fill(UIColor(red: 1.0, green: 0.8, blue: 0.2, alpha: 0.9),
                            rect: viewRect(dr, surface: surface), context: context)
            text("D", at: CGPoint(x: d.x - 4, y: d.y - 8), size: 12, color: .black, surface: surface, context: context)
            for p in d.pickups {
                let pr = CGRect(x: p.x - 8, y: p.y - 8, width: 16, height: 16)
                let color = p.isCoin ? UIColor.yellow : UIColor(red: 0.4, green: 0.9, blue: 1.0, alpha: 0.95)
                FBRenderer.fill(color, rect: viewRect(pr, surface: surface), context: context)
            }
        }
        if overlays.endoplushVisible {
            let e = overlays.endoplush
            let er = CGRect(x: e.x - 14, y: e.y - 14, width: 28, height: 28)
            FBRenderer.fill(UIColor(red: 0.8, green: 0.2, blue: 0.2, alpha: 0.9),
                            rect: viewRect(er, surface: surface), context: context)
            text("E", at: CGPoint(x: e.x - 4, y: e.y - 8), size: 12, color: .white, surface: surface, context: context)
        }
    }

    // MARK: Custom-night minigame threat layers

    private func drawMinigameThreats(surface: CGRect, context: CGContext) {
        guard !boss.isBossNight else { return }
        // Coffee (40) - pong math tablet.
        if minigameThreats.coffee.active, !minigameThreats.coffee.cleared {
            let c = minigameThreats.coffee
            FBRenderer.fill(UIColor(white: 0.06, alpha: 0.85), rect: viewRect(CGRect(x: 120, y: 40, width: 400, height: 280), surface: surface), context: context)
            FBRenderer.stroke(UIColor(white: 0.5, alpha: 0.8), rect: viewRect(CGRect(x: 120, y: 40, width: 400, height: 280), surface: surface), context: context)
            FBRenderer.fill(UIColor.white.withAlphaComponent(0.9), rect: viewRect(CGRect(x: c.ballX - 4, y: c.ballY - 4, width: 8, height: 8), surface: surface), context: context)
            FBRenderer.fill(UIColor(red: 0.9, green: 0.5, blue: 0.9, alpha: 0.95), rect: viewRect(CGRect(x: 148, y: c.bunnyY - 8, width: 64, height: 16), surface: surface), context: context)
            text("COFFEE PONG \(c.rallies)/\(c.minRallies)", at: CGPoint(x: 132, y: 36), size: 11, color: .white, surface: surface, context: context)
        }
        // Animdude (41) - platformer window.
        if minigameThreats.animdude.active, !minigameThreats.animdude.cleared {
            let a = minigameThreats.animdude
            FBRenderer.fill(UIColor(white: 0.06, alpha: 0.85), rect: viewRect(CGRect(x: 20, y: 150, width: 600, height: 210), surface: surface), context: context)
            for obstacle in a.obstacles {
                FBRenderer.fill(UIColor(red: 0.8, green: 0.3, blue: 0.2, alpha: 0.9), rect: viewRect(CGRect(x: obstacle.x, y: 300 - obstacle.height, width: obstacle.width, height: obstacle.height), surface: surface), context: context)
            }
            FBRenderer.fill(UIColor(red: 0.7, green: 0.7, blue: 0.8, alpha: 0.95), rect: viewRect(CGRect(x: 60, y: 300 - a.playerY, width: 40, height: 40), surface: surface), context: context)
            text("ANIMDUDE LIVES \(a.lives)", at: CGPoint(x: 36, y: 160), size: 11, color: .white, surface: surface, context: context)
        }
        // Security (50) - RPG mini battle window.
        if minigameThreats.security.active, minigameThreats.security.battle {
            let s = minigameThreats.security
            FBRenderer.fill(UIColor(white: 0.06, alpha: 0.85), rect: viewRect(CGRect(x: 250, y: 264, width: 140, height: 80), surface: surface), context: context)
            FBRenderer.stroke(UIColor(red: 0.6, green: 0.7, blue: 0.9, alpha: 0.9), rect: viewRect(CGRect(x: 250, y: 264, width: 140, height: 80), surface: surface), context: context)
            let playerBar = CGRect(x: 258, y: 296, width: 124, height: 8)
            FBRenderer.fill(UIColor(red: 0.9, green: 0.3, blue: 0.2, alpha: 0.95), rect: viewRect(playerBar, surface: surface), context: context)
            let enemyBar = CGRect(x: 258, y: 280, width: 124 * CGFloat(max(0, min(1, s.enemyHP))), height: 8)
            FBRenderer.fill(UIColor(red: 0.9, green: 0.3, blue: 0.2, alpha: 0.95), rect: viewRect(enemyBar, surface: surface), context: context)
            let fightRect = CGRect(x: 282, y: 322, width: 40, height: 14)
            FBRenderer.fill(UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 0.95), rect: viewRect(fightRect, surface: surface), context: context)
            text("FIGHT", at: CGPoint(x: fightRect.minX + 6, y: fightRect.minY + 3), size: 9, color: .black, surface: surface, context: context)
            let healRect = CGRect(x: 322, y: 322, width: 40, height: 14)
            FBRenderer.fill(UIColor(red: 0.95, green: 0.75, blue: 0.2, alpha: 0.95), rect: viewRect(healRect, surface: surface), context: context)
            text("HEAL", at: CGPoint(x: healRect.minX + 10, y: healRect.minY + 3), size: 9, color: .black, surface: surface, context: context)
            text("SECURITY BATTLE", at: CGPoint(x: 262, y: 266), size: 10, color: .white, surface: surface, context: context)
        }
        // DJ Music Man (87) - rhythm door sequence.
        if minigameThreats.djMusicMan.active, !minigameThreats.djMusicMan.cleared {
            let dj = minigameThreats.djMusicMan
            FBRenderer.fill(UIColor(white: 0.06, alpha: 0.85), rect: viewRect(CGRect(x: 60, y: 120, width: 520, height: 160), surface: surface), context: context)
            FBRenderer.stroke(UIColor(red: 0.6, green: 0.7, blue: 0.9, alpha: 0.9), rect: viewRect(CGRect(x: 60, y: 120, width: 520, height: 160), surface: surface), context: context)
            let leftRect = CGRect(x: 40, y: 150, width: 70, height: 60)
            let rightRect = CGRect(x: 530, y: 150, width: 70, height: 60)
            FBRenderer.fill(UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 0.9), rect: viewRect(leftRect, surface: surface), context: context)
            FBRenderer.fill(UIColor(red: 0.95, green: 0.45, blue: 0.2, alpha: 0.9), rect: viewRect(rightRect, surface: surface), context: context)
            text("DJ MUSIC MAN - TAP THE DOOR BUTTONS", at: CGPoint(x: 110, y: 122), size: 10, color: .white, surface: surface, context: context)
        }
        // Foxy.EXE (89) - glitch screen anomalies.
        if minigameThreats.foxyEXE.active, !minigameThreats.foxyEXE.cleared {
            let fx = minigameThreats.foxyEXE
            FBRenderer.fill(UIColor(white: 0.06, alpha: 0.85), rect: viewRect(CGRect(x: 0, y: 0, width: 640, height: 360), surface: surface), context: context)
            for faker in fx.anomalies {
                FBRenderer.fill(UIColor(red: 0.95, green: 0.3, blue: 0.2, alpha: 0.95), rect: viewRect(faker.rect, surface: surface), context: context)
                text("FAKE", at: CGPoint(x: faker.rect.minX + 26, y: faker.rect.minY + 14), size: 10, color: .black, surface: surface, context: context)
            }
            let aggroBar = CGRect(x: 10, y: 340, width: 120, height: 10)
            FBRenderer.fill(UIColor(red: 0.9, green: 0.3, blue: 0.2, alpha: 0.95), rect: viewRect(CGRect(x: 10, y: 340, width: CGFloat(max(0, min(120, fx.aggro * 120))), height: 10), surface: surface), context: context)
            text("FOXEY.EXE AGGRO \(Int(fx.aggro * 10))", at: CGPoint(x: 130, y: 342), size: 10, color: .white, surface: surface, context: context)
        }
    }

    private func drawNightmareVariants(surface: CGRect, context: CGContext) {
        guard boss.isBossNight else { return }
        if nightmareVariants.nightmareFreddyFlashActive() {
            text("NIGHTMARE FREDDIE LATCH", at: CGPoint(x: 250, y: 150), size: 11, color: UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 1), surface: surface, context: context)
        }
        if nightmareVariants.nightmareBonnieActive() {
            let side = nightmareVariants.nightmareBonnieSide()
            if let doorRect = (side < 0 ? zones[.leftDoor] : zones[.rightDoor]) {
                FBRenderer.fill(UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 0.55), rect: viewRect(doorRect, surface: surface), context: context)
            }
            text("NIGHTMARE BONNIE ->", at: CGPoint(x: 250, y: 250), size: 11, color: UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 1), surface: surface, context: context)
        }
        if nightmareVariants.nightmareChicaActive() {
            let turn = nightmareVariants.nightmareChicaHeadTurned()
            FBRenderer.fill((turn ? UIColor.red : UIColor(white: 0.85, alpha: 1)).withAlphaComponent(turn ? 0.9 : 0.15), rect: viewRect(CGRect(x: 120, y: 150, width: 400, height: 90), surface: surface), context: context)
            text("NIGHTMARE CHICA WINDOW", at: CGPoint(x: 180, y: 152), size: 11, color: .white, surface: surface, context: context)
        }
        if nightmareVariants.nightmareFoxyActive() {
            text("NIGHTMARE FOXY COUNTDOWN", at: CGPoint(x: 230, y: 160), size: 11, color: .white, surface: surface, context: context)
        }
        text("NIGHTMARE FINALE TEMP \(Int(state.temperature))", at: CGPoint(x: 120, y: 140), size: 11, color: .white, surface: surface, context: context)
    }
}




