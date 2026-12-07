import UIKit

/// Renders either Fazsweep board on a fixed 160x144 logical surface. Sprites
/// come from the ingested UMT export; before that, the scene draws readable
/// placeholders so the native path remains verifiable end to end.
final class FredsweeperScene: FBScene {
    let title: String
    var viewport: CGRect = .zero
    private let board: FredsweeperBoard
    private let golden: Bool
    private let surface = CGSize(width: 160, height: 144)
    private var flagMode = false

    init(golden: Bool = false) {
        self.golden = golden
        self.title = golden ? "Golden Fazsweep" : "Freddy Fazsweep"
        self.board = FredsweeperBoard(
            width: golden ? 20 : 10,
            height: golden ? 16 : 8,
            tileSize: golden ? 8 : 16,
            mines: golden ? 60 : 10
        )
    }

    func update(_ dt: TimeInterval) {
        board.advance(dt)
    }

    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .up: board.moveCursor(dx: 0, dy: -1)
        case .down: board.moveCursor(dx: 0, dy: 1)
        case .left: board.moveCursor(dx: -1, dy: 0)
        case .right: board.moveCursor(dx: 1, dy: 0)
        case .primary:
            let x = board.cursor.x
            let y = board.cursor.y
            if flagMode {
                let toggled = board.toggleFlag(x: x, y: y)
                if toggled { FBAudio.shared.playSFX("sfxBitPlace") }
            } else {
                let before = board.phase
                let outcome = board.reveal(x: x, y: y)
                handleRevealOutcome(outcome, beforePhase: before)
                if !outcome.changed {
                    let chordBefore = board.phase
                    let chord = board.chord(x: x, y: y)
                    handleRevealOutcome(chord, beforePhase: chordBefore)
                }
            }
        case .secondary, .extra:
            flagMode.toggle()
        case .pointer(let rawPoint, let phase):
            guard phase == .began else { return }
            let point = FBRenderer.logicalPoint(rawPoint, logical: surface, in: viewport)
            let cell = cell(at: point)
            guard cell.x >= 0, cell.y >= 0 else { return }
            if flagMode {
                let toggled = board.toggleFlag(x: cell.x, y: cell.y)
                if toggled { FBAudio.shared.playSFX("sfxBitPlace") }
            } else {
                let before = board.phase
                let outcome = board.reveal(x: cell.x, y: cell.y)
                handleRevealOutcome(outcome, beforePhase: before)
                if !outcome.changed { 
                    let chordBefore = board.phase
                    let chord = board.chord(x: cell.x, y: cell.y)
                    handleRevealOutcome(chord, beforePhase: chordBefore)
                }
            }
        case .menu, .systemPause:
            break
        }
    }

    private func handleRevealOutcome(_ outcome: FredsweeperOutcome, beforePhase: FredsweeperPhase) {
        if outcome.hitMine {
            FBAudio.shared.playSFX("sfxBitExplosion")
        } else if outcome.changed {
            FBAudio.shared.playSFX("sfxBitCrunch")
        }
        if beforePhase != .won && board.phase == .won {
            awardWin()
        }
    }

    private func awardWin() {
        let id = golden ? 7 : 0
        let amount = (FBGameState.shared.night == .mode("Endless")) ? 20 : 30
        let state = FBGameState.shared
        state.tokens += amount
        // 2.2.3 GML: TokensPerMinigame[0] += 30 even when Endless awards 20 tokens.
        state.addTokensPerMinigame(id: id, amount: 30)
        let time = Int(board.elapsed.rounded(.down))
        // GML: lower timer is better for timer-based hi-score.
        if time > 0 {
            let current = state.hiScores[id]
            if current == 0 || time < current { state.setRunHiScore(id: id, value: time) }
            let overall = state.records.hiScoresOverall.count > id ? state.records.hiScoresOverall[id] : 0
            if overall == 0 || time < overall { state.setOverallHiScore(id: id, value: time) }
        }
        FBAudio.shared.playSFX("sfxBitBoost")
    }

    private func cell(at point: CGPoint) -> (x: Int, y: Int) {
        let origin = CGPoint(x: 8, y: 24)
        let size = CGFloat(board.tileSize)
        return (
            Int((point.x - origin.x) / size),
            Int((point.y - origin.y) / size)
        )
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let frame = FBRenderer.fitRect(logical: surface, in: bounds)
        let scale = frame.width / surface.width
        FBRenderer.fill(UIColor.black, rect: frame, context: context)

        let origin = CGPoint(x: frame.origin.x + 8 * scale, y: frame.origin.y + 24 * scale)
        let tile = CGFloat(board.tileSize) * scale

        for y in 0..<board.height {
            for x in 0..<board.width {
                let rect = CGRect(
                    x: origin.x + CGFloat(x) * tile,
                    y: origin.y + CGFloat(y) * tile,
                    width: tile,
                    height: tile
                )
                let cover = board.cover(x: x, y: y) ?? 0
                let value = board.tile(x: x, y: y) ?? 0
                drawCell(cover: cover, value: value, rect: rect, context: context)
                if golden && board.cursor.x == x && board.cursor.y == y {
                    FBRenderer.stroke(UIColor.yellow, rect: rect, width: 1, context: context)
                }
            }
        }

        let status = "\(FredsweeperBoard.formatTime(board.elapsed))  \(board.remaining)"
        FBRenderer.text(status, at: CGPoint(x: frame.origin.x + 8 * scale, y: frame.origin.y + 6 * scale),
                        size: max(9, 10 * scale), color: .white, context: context)
        FBRenderer.text(flagMode ? "FLAG" : "REVEAL",
                        at: CGPoint(x: frame.maxX - 52 * scale, y: frame.origin.y + 6 * scale),
                        size: max(9, 10 * scale), color: flagMode ? .yellow : .white, context: context)
    }

    private func drawCell(cover: Int, value: Int, rect: CGRect, context: CGContext) {
        let spriteSet = golden ? "tilesSmall" : "tiles"
        if cover == 1 {
            FBRenderer.draw(FBAssets.shared.frame(set: spriteSet, index: 0), in: rect, context: context)
        } else if cover == 2 {
            FBRenderer.draw(FBAssets.shared.frame(set: spriteSet, index: 1), in: rect, context: context)
        } else if value == 9 {
            FBRenderer.draw(FBAssets.shared.frame(set: spriteSet, index: 16), in: rect, context: context)
        } else {
            FBRenderer.draw(FBAssets.shared.frame(set: spriteSet, index: value + 2), in: rect, context: context)
        }
    }
}
