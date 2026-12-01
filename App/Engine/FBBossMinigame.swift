import Foundation

/// Shared result handed back from a boss minigame to the office scene.
///
/// The GameMaker routes hand control to `oHappiestDayDrawer`, `oSalvage` and
/// `oFredbearManager` and then read `global.BossPhase`, `global.Progress` and
/// the score screen. The native port keeps that hand-off explicit so the office
/// remains the owner of the night state while each minigame owns its own input
/// and presentation.
struct FBBossResult {
    let success: Bool
    let score: Int
    let elapsed: TimeInterval
    let detail: String

    static func win(score: Int, elapsed: TimeInterval, detail: String) -> FBBossResult {
        FBBossResult(success: true, score: score, elapsed: elapsed, detail: detail)
    }

    static func fail(score: Int, elapsed: TimeInterval, detail: String) -> FBBossResult {
        FBBossResult(success: false, score: score, elapsed: elapsed, detail: detail)
    }
}

/// A boss scene reports exactly once, then the host reactivates the office.
protocol FBBossMinigameScene: FBScene {
    var onComplete: ((FBBossResult) -> Void)? { get set }
}

/// Phase counts and score gates shared by the office and the boss scenes.
/// Values mirror the route phase progression in `oCamera_Step_0` and the
/// per-route completion checks in the three boss objects.
enum FBBossMinigameRules {
    static func phases(for mode: FBBossMode) -> Int {
        switch mode {
        case .none: return 0
        case .happiestDay: return 3
        case .salvage: return 3
        case .fredbear: return 1
        }
    }

    static func scoreTarget(for mode: FBBossMode) -> Int {
        switch mode {
        case .none: return 0
        case .happiestDay: return 6
        case .salvage: return 100
        case .fredbear: return 8
        }
    }
}
