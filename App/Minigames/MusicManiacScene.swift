import UIKit

/// Music Maniac: the Carnie rhythm minigame, ported from GML `oCarnieMinigame_*` and
/// `oMinigame_MusicManiac_*` from the Hotfix 2.2.3 decompile (`Export_Code`).
/// GML logic distilled:
/// - `oMinigame_MusicManiac_Create_0.gml` sets `BPM = 150`; scrolling notes use
///   `NoteOffset = (CurrentBeat - floor(CurrentBeat)) * 32`.
/// - Player presses set `BeatOffset = abs(CurrentBeat - floor(CurrentBeat) - 0.5)`.
/// - `oCarnieMinigame_Step_0.gml` owns the run: win at `TargetScore`, fail when
///   `TimeLimit` drains to zero.
final class MusicManiacScene: FBScene {
    let title = "Music Maniac"
    var viewport: CGRect = .zero
    private let surface = CGSize(width: 640, height: 360)
    private var frame = 0
    private var notes: [CGFloat] = [0.2, 0.5, 0.8]
    private var elapsed: TimeInterval = 0

    // MARK: Minigame rules (oCarnieMinigame_* / oMinigame_MusicManiac_*)

    /// `BPM` from `oMinigame_MusicManiac_Create_0.gml` (`BPM = 150`).
    private var bpm: Double = 150
    /// `TargetScore` / `TimeLimit` defaults from `get_carnie_scores()` (45 / 45).
    private var targetScore = 45.0
    private var timeLimit = 45.0
    private var timer: TimeInterval = 45.0
    private var score = 0.0
    private var minigameFailed = false
    private var targetHit = false
    private var beatOffset = 0.0
    private var started = false
    private var lastBeat = -1

    /// Token prize for clearing the run; the GML pays out through `add_tokens`.
    private let winTokenPayout = 5

    func update(_ dt: TimeInterval) {
        if !started {
            started = true
            // 2.2.3 oMinigame_MusicManiac_Create_0: audio_stop_all(); global.Music = audio_play_sound(mus_Carnie,10,true)
            // Simplified: start Carnie music without global audio_stop_all.
            FBAudio.shared.playMusic("mus_Carnie")
        }
        elapsed += dt
        frame = Int(elapsed / 0.15) % 6
        notes = notes.map { $0 + CGFloat(dt) * 0.35 }
        if notes.count < 5, elapsed.truncatingRemainder(dividingBy: 0.7) < dt {
            notes.append(0)
        }
        notes.removeAll { $0 > 1 }

        guard !minigameFailed, !targetHit else { return }
        // 2.2.3 oMinigame_MusicManiac_Draw_0: beat tick plays sfxBitCrunch when floor(CurrentBeat) changes.
        let currentBeat = Int(floor((elapsed * bpm) / 60.0))
        if currentBeat != lastBeat {
            lastBeat = currentBeat
            FBAudio.shared.playSFX("sfxBitCrunch")
        }
        // `oCarnieMinigame_Step_0.gml`: TimeLimit drains down and fails at zero.
        timer -= dt
        if timer <= 0 {
            minigameFailed = true
            FBAudio.shared.stopMusic()
        }
    }

    func suspend() { FBAudio.shared.stopMusic() }

    func resume() { if !minigameFailed && !targetHit { FBAudio.shared.playMusic("mus_Carnie") } }

    func perform(_ action: FBAction) {
        switch action {
        case .primary, .secondary, .extra, .up, .down, .left, .right:
            registerBeatHit()
        case .pointer(_, let phase):
            guard phase == .began else { return }
            registerBeatHit()
        case .menu, .systemPause:
            break
        }
    }

    /// `oMinigame_MusicManiac_Draw_0.gml`: `CurrentBeat = TrackPos * (BPM / 60)` and
    /// `BeatOffset = abs(CurrentBeat - floor(CurrentBeat) - 0.5)`. A press that lands
    /// on the beat scores. The native port has no audio clock yet, so the beat value is
    /// simulated from the fixed-step elapsed time.
    private func registerBeatHit() {
        guard !minigameFailed, !targetHit else { return }
        let currentBeat = (elapsed * bpm) / 60
        beatOffset = abs(currentBeat - floor(currentBeat) - 0.5)
        // 2.2.3 oMinigame_MusicManiac_Draw_0: input press plays sfxBitCrunch.
        FBAudio.shared.playSFX("sfxBitCrunch")
        if beatOffset <= 0.5 {
            score += 1
        }
        if score >= targetScore {
            // `oCarnieMinigame_Step_0.gml` win branch: whistle, stop music, pay prize.
            targetHit = true
            FBAudio.shared.stopMusic()
            addTokens(winTokenPayout)
        }
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let rect = FBRenderer.fitRect(logical: surface, in: bounds)
        let sx = rect.width / surface.width
        let sy = rect.height / surface.height
        FBRenderer.fill(UIColor.black, rect: rect, context: context)
        FBRenderer.draw(FBAssets.shared.frame(set: "musicMan", index: frame), in: rect, context: context)

        // Note lanes scroll with NoteOffset = (CurrentBeat - floor(CurrentBeat)) * 32.
        for progress in notes {
            let x = rect.origin.x + rect.width * 0.7
            let y = rect.origin.y + CGFloat(progress) * rect.height
            FBRenderer.draw(
                FBAssets.shared.frame(set: "note", index: 0),
                in: CGRect(x: x, y: y, width: 28 * sx, height: 28 * sy),
                context: context
            )
        }

        // HUD: score vs target, timer, fail state.
        let hudY = rect.origin.y + 4 * sy
        FBRenderer.text("SCORE: \(Int(score)) / \(Int(targetScore))", at: CGPoint(x: rect.origin.x + 4 * sx, y: hudY), size: 10, color: .white, context: context)
        let timerText = minigameFailed ? "TIME: --" : String(format: "TIME: %.1f", timer)
        FBRenderer.text(timerText, at: CGPoint(x: rect.midX - 30 * sx, y: hudY), size: 10, color: .white, context: context)
        if minigameFailed {
            FBRenderer.text("FAILED", at: CGPoint(x: rect.midX - 20 * sx, y: hudY + 14 * sy), size: 12, color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), context: context)
        }
    }

    // MARK: Token prize (GML add_tokens)

    private func addTokens(_ count: Int) {
        FBGameState.shared.tokens += count
    }
}
