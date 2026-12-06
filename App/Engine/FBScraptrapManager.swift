import Foundation

/// Scraptrap (63) - 2.2.3 GML: oScraptrap_*, oControlPanel_*.
/// Back-office task panel; must finish generated tasks before the kill timer
/// reaches night end. Native simplified: turnaround panel, tap to open/close,
/// tap task to start it; no 3D tablet slide, no audio, no custom task lists.
final class FBScraptrapManager {
    static let id = 63

    var onJumpscare: ((Int) -> Void)?

    private let state = FBGameState.shared
    private var nightNumber = 1
    private var difficulty = 1
    private var appliedHour = -1

    struct Task {
        var title: String
        var duration: Double
        var rank: Int
        var offset: Double
    }

    private(set) var tasks: [Task] = []
    private(set) var timeToKill: Double = 0
    private(set) var taskRunning: Int? = nil
    private(set) var taskProgress: Double = 0
    private(set) var tabletUp = false

    private static let shortNames = ["Clean Monitors","Do a Backflip","Wash Hands","Print New Menus","Order Pizza Kits","Readjust Cameras","Burp BB","Blow Nose"]
    private static let mediumNames = ["Wipe Windows","Take Out Trash","Wash Dishes","Tune Bonnie's Guitar","Spit-Shine Foxy's Hook","Recycle Pizza Slices","Review Fanart","Board Up Saferoom"]
    private static let longNames = ["Forge Financial Reports","Repair Ballpit Continuum","Take Inventory","Bake Birthday Cakes","Wash Table Cloths","Grovel","Record New Showtapes","Build Ultimate Body"]

    func configure(night: FBNight, difficulty: Int) {
        switch night {
        case .number(let value): nightNumber = max(1, value)
        case .mode: nightNumber = 5
        }
        self.difficulty = max(1, difficulty)
        appliedHour = -1
        let ai = state.aiLevels[Self.id]
        buildTasks(ai: ai)
        tabletUp = false
    }

    func update(dt: TimeInterval, hour: Int, timer: Double) {
        applySchedule(upToHour: hour)
        let ai = state.aiLevels[Self.id]
        guard ai > 0 else { return }

        if timeToKill + timer >= 360 && !tasks.isEmpty {
            onJumpscare?(Self.id)
            tasks = []
            return
        }

        if let running = taskRunning, !tasks.isEmpty {
            let idx = min(running, tasks.count - 1)
            let dur = max(0.001, tasks[idx].duration)
            taskProgress += dt * 100.0 / dur
            if taskProgress >= 100 {
                tasks.remove(at: idx)
                taskRunning = nil
                taskProgress = 0
                // block_tokens() simplified no-op.
                // 2.2.3 oControlPanel_*: task done cue.
                FBAudio.shared.playSFX("sfxControlPanel_TaskDone")
            }
        }
    }

    func togglePanel() {
        guard isActive, !state.camUp else { return }
        tabletUp.toggle()
        state.panelUp = tabletUp
        // 2.2.3 oControlPanel_*: open/close cues.
        FBAudio.shared.playSFX(tabletUp ? "sfxControlPanel_Open" : "sfxControlPanel_Close")
    }

    func closePanel() {
        guard tabletUp else { return }
        tabletUp = false
        state.panelUp = false
        FBAudio.shared.playSFX("sfxControlPanel_Close")
    }

    func startTask(at index: Int) {
        guard taskRunning == nil, tasks.indices.contains(index) else { return }
        taskRunning = index
        taskProgress = 0
        timeToKill -= tasks[index].duration
        // 2.2.3 oControlPanel_*: select cue.
        FBAudio.shared.playSFX("sfxControlPanel_Select")
    }

    func startNextTask() {
        guard let first = tasks.indices.first, taskRunning == nil else { return }
        startTask(at: first)
    }

    var isActive: Bool { state.aiLevels[Self.id] > 0 }

    private func buildTasks(ai: Int) {
        tasks = []
        timeToKill = 0
        let nightLength = 6.0 / max(1.0, state.nightSpeedup)
        let n = max(1, Int(ceil(nightLength / 2.0)))
        let factorBase = 10.0 + 10.0 * Double(ai) / 20.0
        for dur in 0...2 {
            if Int(nightLength) % 2 == 1 && dur == 2 { continue }
            let factorMul = dur == 0 ? 0.2 : (dur == 1 ? 1.0 : 3.0)
            let names = dur == 0 ? Self.shortNames : (dur == 1 ? Self.mediumNames : Self.longNames)
            for i in 0..<n {
                let duration = factorBase * factorMul
                tasks.append(Task(title: names[i % names.count], duration: duration, rank: dur + 1, offset: 0))
                timeToKill += duration
            }
        }
        for i in tasks.indices { tasks[i].offset = Double(i * 27) }
        // GML destroys Scraptrap if tasks cannot fit before night end.
        if timeToKill + state.progress >= 360 { tasks = [] }
    }

    private func applySchedule(upToHour hour: Int) {
        guard hour != appliedHour else { return }
        let levels = FBNightSchedule.levels(night: nightNumber, throughHour: hour, difficulty: difficulty)
        for (id, value) in levels { state.aiLevels[id] = max(state.aiLevels[id], value) }
        appliedHour = hour
        if tasks.isEmpty && state.aiLevels[Self.id] > 0 { buildTasks(ai: state.aiLevels[Self.id]) }
    }
}
