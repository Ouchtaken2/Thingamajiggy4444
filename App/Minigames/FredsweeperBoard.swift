import Foundation

/// Swift model for the Freddy Fazsweep / Golden Fazsweep boards.
///
/// Semantics mirror the decompiled GameMaker scripts: `tiles` holds 0-8 for
/// adjacent-mine counts and 9 for mines; `covers` uses 1 = hidden,
/// 2 = flagged, 0 = revealed. Mines are placed after the first reveal, with a
/// radius-2 safe zone around that first click (`initialize_board`).
enum FredsweeperPhase {
    case waiting, playing, won, lost
}

struct FredsweeperOutcome {
    var changed = false
    var hitMine = false
}

final class FredsweeperBoard {

    let width: Int
    let height: Int
    let tileSize: Int
    let mines: Int

    private(set) var tiles: [Int]
    private(set) var covers: [Int]
    private(set) var phase: FredsweeperPhase = .waiting
    private(set) var elapsed: TimeInterval = 0
    private(set) var endTimer: TimeInterval = 0
    private(set) var cleared = 0
    private(set) var cursor: CGPointValue = CGPointValue(x: 0, y: 0)

    init(width: Int, height: Int, tileSize: Int, mines: Int) {
        self.width = max(1, width)
        self.height = max(1, height)
        self.tileSize = max(1, tileSize)
        let cells = max(1, self.width * self.height)
        self.mines = min(max(0, mines), cells - 1)
        self.tiles = Array(repeating: 0, count: cells)
        self.covers = Array(repeating: 1, count: cells)
        self.cursor = CGPointValue(x: self.width / 2, y: self.height / 2)
    }

    var cellCount: Int { width * height }
    var remaining: Int { cellCount - mines - cleared }

    private func index(x: Int, y: Int) -> Int? {
        guard x >= 0, x < width, y >= 0, y < height else { return nil }
        return y * width + x
    }

    private func point(_ index: Int) -> (x: Int, y: Int) {
        (index % width, index / width)
    }

    private func neighbours(x: Int, y: Int) -> [Int] {
        var result: [Int] = []
        for dy in -1...1 {
            for dx in -1...1 where !(dx == 0 && dy == 0) {
                if let i = index(x: x + dx, y: y + dy) { result.append(i) }
            }
        }
        return result
    }

    func reset() {
        tiles = Array(repeating: 0, count: cellCount)
        covers = Array(repeating: 1, count: cellCount)
        phase = .waiting
        elapsed = 0
        endTimer = 0
        cleared = 0
        cursor = CGPointValue(x: width / 2, y: height / 2)
    }

    func tile(x: Int, y: Int) -> Int? {
        guard let i = index(x: x, y: y) else { return nil }
        return tiles[i]
    }

    func cover(x: Int, y: Int) -> Int? {
        guard let i = index(x: x, y: y) else { return nil }
        return covers[i]
    }

    /// Mirrors `initialize_board`: random mines, never within distance 2 of
    /// the first click, then neighbour counts for every safe cell.
    private func placeMines(aroundX: Int, aroundY: Int) {
        guard phase == .waiting else { return }

        func safe(_ cell: Int) -> Bool {
            let p = point(cell)
            let dx = Double(p.x - aroundX)
            let dy = Double(p.y - aroundY)
            return (dx * dx + dy * dy) >= 4
        }

        var placed = 0
        var attempts = 0
        let limit = cellCount * 32
        while placed < mines && attempts < limit {
            let target = Int.random(in: 0..<cellCount)
            if tiles[target] == 0 && safe(target) {
                tiles[target] = 9
                placed += 1
            }
            attempts += 1
        }
        // Tiny boards may not have enough cells outside the radius.
        if placed < mines {
            for cell in 0..<cellCount where placed < mines && tiles[cell] == 0 {
                tiles[cell] = 9
                placed += 1
            }
        }
        for cell in 0..<cellCount where tiles[cell] != 9 {
            let p = point(cell)
            tiles[cell] = neighbours(x: p.x, y: p.y).filter { tiles[$0] == 9 }.count
        }
    }

    @discardableResult
    func reveal(x: Int, y: Int) -> FredsweeperOutcome {
        guard let first = index(x: x, y: y) else { return FredsweeperOutcome() }
        if phase == .waiting {
            placeMines(aroundX: x, aroundY: y)
            phase = .playing
        }
        guard phase == .playing else { return FredsweeperOutcome() }

        let hit = revealCell(first)
        refreshCleared()
        checkWin()
        return FredsweeperOutcome(changed: true, hitMine: hit)
    }

    /// Recursive flood fill for zero tiles, rewritten iteratively so deep
    /// boards cannot overflow the stack.
    private func revealCell(_ start: Int) -> Bool {
        guard covers[start] == 1 else { return false }
        covers[start] = 0
        if tiles[start] == 9 {
            phase = .lost
            return true
        }
        guard tiles[start] == 0 else { return false }

        var pending = [start]
        while let current = pending.popLast() {
            let p = point(current)
            for neighbour in neighbours(x: p.x, y: p.y) {
                guard covers[neighbour] == 1, tiles[neighbour] != 9 else { continue }
                covers[neighbour] = 0
                if tiles[neighbour] == 0 { pending.append(neighbour) }
            }
        }
        return false
    }

    @discardableResult
    func toggleFlag(x: Int, y: Int) -> Bool {
        guard phase == .waiting || phase == .playing,
              let i = index(x: x, y: y) else { return false }
        if covers[i] == 1 {
            covers[i] = 2
            return true
        } else if covers[i] == 2 {
            covers[i] = 1
            return true
        }
        return false
    }

    /// Chord: clicking a revealed number with the correct number of adjacent
    /// flags reveals the remaining neighbours. Used by both board variants.
    @discardableResult
    func chord(x: Int, y: Int) -> FredsweeperOutcome {
        guard phase == .playing,
              let centre = index(x: x, y: y),
              covers[centre] == 0 else { return FredsweeperOutcome() }
        let number = tiles[centre]
        guard (1...8).contains(number) else { return FredsweeperOutcome() }

        var flags = 0
        var candidates: [Int] = []
        for neighbour in neighbours(x: x, y: y) {
            if covers[neighbour] == 2 { flags += 1 }
            else if covers[neighbour] == 1 { candidates.append(neighbour) }
        }
        guard flags == number, !candidates.isEmpty else { return FredsweeperOutcome() }

        var result = FredsweeperOutcome(changed: true)
        for candidate in candidates where covers[candidate] == 1 {
            if revealCell(candidate) { result.hitMine = true }
        }
        refreshCleared()
        if phase != .lost { checkWin() }
        return result
    }

    func advance(_ dt: TimeInterval) {
        if phase == .won || phase == .lost {
            endTimer += dt
            if phase == .lost && endTimer >= 1 && remaining > 0 {
                covers = Array(repeating: 0, count: cellCount)
            }
            if endTimer >= 3 { reset() }
            return
        }
        if phase == .playing { elapsed += dt }
    }

    func moveCursor(dx: Int, dy: Int) {
        cursor = CGPointValue(
            x: min(max(cursor.x + dx, 0), width - 1),
            y: min(max(cursor.y + dy, 0), height - 1)
        )
    }

    private func refreshCleared() {
        cleared = zip(covers, tiles).filter { $0.0 == 0 && $0.1 != 9 }.count
    }

    private func checkWin() {
        guard phase == .playing, remaining == 0 else { return }
        phase = .won
    }

    static func formatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d", (total / 60) % 60, total % 60)
    }
}

/// Tiny value type so the model does not need to import UIKit.
struct CGPointValue {
    var x: Int
    var y: Int
}
