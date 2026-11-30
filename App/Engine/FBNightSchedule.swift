import Foundation

/// Hourly `ai_set` table from `oCamera_Step_1` in the 2.2.2 export.
///
/// Shape: `table[night][wholeHour][animatronicID] = rawLevel`. The GML switch
/// runs on `get_time()`, which is a float hour, and several `case` labels
/// deliberately fall through. This table folds both quirks:
///
/// - Fractional keys are mapped to the whole hour they belong to, so `0.5` and
///   `0.833` land in hour 0 while `-0.5`/`-0.25` (head-start upgrades) also
///   land in hour 0.
/// - Values from a falling-through block are merged into the label that falls
///   into it (for example night 6 hour 0 also applies the hour -0.5 values).
///
/// `ai_set(id, value)` in GML is
/// `max(aiLevels[id], clamp(round(value * difficultyFactor), aiLevels[id], 20))`,
/// so `levels(night:throughHour:difficulty:)` accumulates the maximum reached
/// value for every hour up to and including `hour`.
enum FBNightSchedule {
    static let table: [Int: [Int: [Int: Int]]] = [
        1: [
            0: [1: 1, 3: 3, 16: 1],
            1: [14: 10],
            2: [1: 5, 2: 3, 16: 5],
            3: [0: 1, 2: 5],
            4: [0: 2, 1: 8, 2: 8],
            5: [0: 5, 3: 5],
        ],
        2: [
            0: [1: 7, 2: 5, 3: 3, 4: 1, 16: 5, 40: 6, 41: 6, 42: 6, 43: 6, 44: 6, 45: 6, 46: 6],
            1: [0: 5, 1: 10, 2: 8, 11: 5, 12: 5, 13: 4, 14: 5],
            2: [5: 5, 12: 8, 13: 6, 14: 10, 20: 5],
            3: [3: 5, 4: 5, 10: 2, 11: 8, 12: 10],
            4: [0: 5, 5: 10, 10: 5, 11: 12, 13: 7, 14: 12, 20: 10],
            5: [0: 12, 1: 15, 2: 15, 3: 10, 4: 10, 10: 7, 12: 15, 13: 10],
        ],
        3: [
            0: [0: 6, 1: 8, 2: 8, 3: 8, 4: 5, 5: 5, 6: 5, 10: 5, 11: 5, 12: 7, 13: 5, 14: 8, 16: 5, 20: 5, 40: 7, 41: 7, 42: 7, 43: 7, 44: 7, 45: 7, 46: 7],
            1: [7: 7, 8: 2, 15: 6, 33: 5],
            2: [8: 5, 9: 5, 14: 12, 18: 2],
            3: [4: 8, 5: 8, 7: 11, 10: 8, 11: 8, 12: 12, 13: 8, 15: 10, 18: 5, 20: 8, 33: 8],
            4: [0: 10, 1: 13, 2: 13, 3: 10, 7: 15, 8: 10, 15: 15, 18: 10, 33: 15],
            5: [4: 12, 5: 12, 7: 12, 8: 12, 10: 12, 11: 12, 12: 12, 13: 12, 15: 13, 18: 13, 20: 12, 33: 13],
        ],
        4: [
            0: [0: 8, 1: 10, 2: 10, 3: 10, 4: 6, 5: 6, 6: 10, 7: 10, 8: 8, 9: 8, 10: 6, 11: 6, 12: 8, 13: 6, 14: 10, 15: 10, 16: 8, 17: 10, 18: 8, 20: 6, 33: 8, 37: 10, 40: 8, 41: 8, 42: 8, 43: 8, 44: 8, 45: 8, 46: 8],
            1: [32: 8],
            2: [14: 13, 19: 3, 30: 5, 31: 5, 35: 8],
            3: [4: 8, 5: 8, 7: 13, 8: 11, 9: 11, 10: 8, 11: 8, 12: 12, 13: 8, 15: 13, 18: 11, 19: 7, 20: 8, 33: 15],
            4: [0: 11, 1: 15, 2: 15, 3: 12, 19: 10, 30: 8, 31: 10, 35: 12],
            5: [19: 12, 30: 12, 31: 12, 32: 12],
        ],
        5: [
            0: [0: 11, 1: 11, 2: 11, 3: 11, 4: 7, 5: 7, 6: 12, 7: 11, 8: 9, 9: 9, 10: 7, 11: 7, 12: 9, 13: 7, 14: 12, 15: 11, 16: 10, 17: 12, 18: 9, 19: 12, 20: 7, 30: 12, 31: 12, 32: 14, 33: 10, 35: 12, 37: 12, 40: 9, 41: 9, 42: 9, 43: 9, 44: 9, 45: 9, 46: 9],
            1: [22: 1, 34: 5, 36: 5, 38: 8],
            2: [14: 16, 19: 15, 21: 1, 22: 5, 23: 8, 24: 8, 30: 15, 31: 15, 32: 17, 35: 15],
            3: [7: 14, 8: 11, 9: 11, 15: 14, 18: 11, 21: 8, 22: 10, 33: 14, 34: 10, 36: 10, 38: 10],
            4: [0: 12, 1: 15, 2: 15, 3: 12, 4: 10, 5: 10, 10: 10, 11: 10, 12: 14, 13: 10, 20: 12, 21: 13, 22: 13, 23: 13, 24: 13, 34: 13, 36: 13, 38: 13],
            5: [21: 15, 22: 15, 23: 15, 24: 15, 34: 15, 36: 15, 38: 15],
        ],
        6: [
            0: [0: 11, 1: 11, 2: 11, 3: 11, 4: 8, 5: 8, 6: 15, 7: 11, 8: 9, 9: 9, 10: 8, 11: 8, 12: 10, 13: 8, 14: 13, 15: 11, 16: 12, 17: 15, 18: 9, 19: 11, 20: 6, 21: 10, 22: 10, 23: 10, 24: 10, 25: 10, 26: 10, 28: 6, 29: 10, 30: 11, 31: 11, 32: 13, 33: 9, 34: 10, 35: 11, 36: 10, 37: 15, 38: 10, 39: 10, 40: 10, 41: 10, 42: 10, 43: 10, 44: 10, 45: 10, 46: 10],
            1: [0: 14, 1: 18, 2: 18, 3: 14, 4: 11, 5: 11, 10: 11, 11: 11, 12: 14, 13: 11, 20: 10, 27: 8, 28: 10],
            2: [7: 13, 8: 12, 9: 12, 14: 15, 15: 13, 18: 12, 33: 13],
            3: [19: 13, 27: 12, 30: 13, 31: 13, 32: 15, 35: 13],
            4: [21: 13, 22: 13, 23: 13, 24: 13, 27: 15, 28: 15, 34: 13, 36: 13, 38: 13],
            5: [0: 16, 1: 18, 2: 18, 3: 16],
        ],
    ]

    /// Highest explicitly scheduled level per ID from hour 0 through `hour`.
    /// The result is difficulty-scaled and capped at 20, matching `ai_set`.
    static func levels(night: Int, throughHour hour: Int, difficulty: Int) -> [Int: Int] {
        guard hour >= 0, let hourly = table[night] else { return [:] }
        let factor = 1.0 + (Double(max(1, difficulty)) - 1.0) * 0.5
        var result: [Int: Int] = [:]
        for h in 0...hour {
            guard let entries = hourly[h] else { continue }
            for (id, raw) in entries {
                let scaled = min(20, max(0, Int((Double(raw) * factor).rounded())))
                result[id] = max(result[id] ?? 0, scaled)
            }
        }
        return result
    }
}
