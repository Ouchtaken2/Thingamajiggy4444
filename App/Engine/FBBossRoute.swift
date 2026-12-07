import Foundation

/// `oCamera.BossMode` from `oCamera_Create_0`.
enum FBBossMode: Int {
    case none = 0
    /// Route 2: the Happiest Day minigame replaces the office devices.
    case happiestDay = 1
    /// Route 3: the Salvage boss fight freezes the office clock.
    case salvage = 2
    /// Route 4: the final Nightmare Fredbear route.
    case fredbear = 3
}

/// Route-selection half of `oCamera_Create_0` and `oCamera_Step_0`.
///
/// The boss *content* lives in `oHappiestDayDrawer`, `oSalvage` and
/// `oFredbearManager`, which are separate scenes/minigames. This type only
/// models what those routes change about the office loop: which devices are
/// available, whether the clock advances, the power-drain rate, and the base
/// brightness.
struct FBBossRoute {
    let mode: FBBossMode
    let route: Int

    /// `global.NightSpeedup`. Story nights force 1 unless the Fredbear route is
    /// active; Endless starts at 3; Custom uses the duration-scaled value carried
    /// in the shared runtime state (set from the Custom Night duration selector).
    let nightSpeedup: Double
    /// `DrainRate = lerp(NightSpeedup, 1, 0.25)`, overridden to 2 on route 4.
    let drainRate: Double
    /// `global.Timer` start = `360 - (360 / global.NightSpeedup)` from `oCamera_Create_0`.
    var nightStart: Double { 360 - (360 / nightSpeedup) }
    /// `global.ProgressToMake` for normal nights (6:00 AM = 360s).
    var progressToMake: Double { 360 }
    /// Back-compat alias; prefer `nightStart` / `progressToMake`.
    var nightLength: Double { nightStart }
    /// `global.BaseBrightness` after the route override.
    let baseBrightness: Double
    /// `oCamera_Step_0` skips the clock block for BossMode 1 and 2.
    let clockFrozen: Bool
    /// Route 4 destroys `oPauser`.
    let pauseDisabled: Bool

    // Route 2 (Happiest Day) device changes from oCamera_Step_0.
    let doorsDisabled: Bool
    let fanDisabled: Bool
    let handheldMonitor: Bool
    /// `global.BossPhase` gates the later Happiest Day levels/brightness.
    let usesBossPhase: Bool

    var isBossNight: Bool { mode != .none }

    var title: String {
        switch mode {
        case .none: return ""
        case .happiestDay: return "HAPPIEST DAY"
        case .salvage: return "SALVAGE"
        case .fredbear: return "NIGHTMARE"
        }
    }

    /// `global.BossPhase` is 0 outside a boss route, so clamp the display.
    func phaseTitle(_ phase: Int) -> String {
        guard isBossNight else { return "" }
        return "\(title) · PHASE \(max(1, phase))"
    }

    /// `oCamera_Create_0`: routes only override the office on night 6 or a
    /// custom night. `Custom`/`Endless` are stored as `.mode(String)`.
    static func resolve(night: FBNight, route: Int) -> FBBossRoute {
        let bossCapable: Bool
        switch night {
        case .number(let value): bossCapable = value == 6
        case .mode(let text): bossCapable = text == "Custom"
        }

        var mode = FBBossMode.none
        if bossCapable {
            switch route {
            case 2: mode = .happiestDay
            case 3: mode = .salvage
            case 4: mode = .fredbear
            default: mode = .none
            }
        }

        // oCamera_Create_0: global.NightSpeedup = 1 for numbered nights (unless
        // Fredbear), 3 for Endless and Fredbear, and the duration-scaled value
        // for Custom nights (set from the Custom Night duration selector).
        let nightSpeedup: Double
        switch night {
        case .mode(let text):
            if text == "Endless" { nightSpeedup = 3 }
            else if text == "Custom" { nightSpeedup = FBGameState.shared.nightSpeedup }
            else { nightSpeedup = 1 }
        case .number: nightSpeedup = 1
        }
        let speedup = (mode == .fredbear) ? 3 : nightSpeedup

        var drain = speedup + (1.0 - speedup) * 0.25
        if mode == .fredbear { drain = 2 }

        // global.BaseBrightness is 0.5 on a standard guard (upgrade 44 -> 0.25,
        // not ported). Happiest Day forces 0.8 for the first phase.
        var brightness = 0.5
        if mode == .happiestDay { brightness = 0.8 }

        return FBBossRoute(
            mode: mode,
            route: route,
            nightSpeedup: speedup,
            drainRate: drain,
            baseBrightness: brightness,
            clockFrozen: mode == .happiestDay || mode == .salvage,
            pauseDisabled: mode == .fredbear,
            doorsDisabled: mode == .happiestDay,
            fanDisabled: mode == .happiestDay,
            handheldMonitor: mode == .happiestDay,
            usesBossPhase: mode == .happiestDay || mode == .salvage
        )
    }

    /// `oCamera_Create_0` lowers the Happiest Day office brightness again once
    /// the player is past the first level.
    func brightness(forPhase phase: Int) -> Double {
        if mode == .happiestDay && phase > 1 { return 0.5 }
        return baseBrightness
    }
}
