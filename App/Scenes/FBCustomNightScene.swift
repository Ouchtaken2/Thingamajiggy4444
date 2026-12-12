import UIKit

/// Simplified native Custom Night setup (2.2.3 `oCustomNight_*` semantics, reduced).
/// Lets the player set per-animatronic AI levels (0-20) and night duration, then
/// starts a Custom night. Challenge presets/UI are not ported.
final class FBCustomNightScene: FBScene {
    let title = "Custom Night"
    var viewport: CGRect = .zero
    var onStart: (() -> Void)?
    var onBack: (() -> Void)?

    private let surface = CGSize(width: 640, height: 360)
    private let chars: [FBAnimatronicInfo]
    private var selected = 0
    private var scroll = 0
    private let visibleRows = 10
    private var durationHours = 6 // GML: NightSpeedup = 6 / hours

    // Rows: [0..<chars.count] = animatronics, chars.count = duration, chars.count+1 = start
    private var totalRows: Int { chars.count + 2 }

    init() {
        // Include all animatronic data entries; they are the GML custom-night roster source.
        chars = FBAnimatronicData.all
    }

    func update(_ dt: TimeInterval) {}
    func suspend() {}
    func resume() {}

    func perform(_ action: FBAction) {
        switch action {
        case .up:
            selected = max(0, selected - 1)
            ensureVisible()
            // `oCustomNightMenu`, `oCustomNightTile`, `oCustomNightDurationSelector`: `sfxBump`.
            FBAudio.shared.playSFX("sfxBump")
        case .down:
            selected = min(totalRows - 1, selected + 1)
            ensureVisible()
            FBAudio.shared.playSFX("sfxBump")
        case .left:
            adjust(-1)
        case .right, .primary, .extra:
            if selected == chars.count + 1 {
                startNight()
            } else {
                adjust(1)
            }
        case .secondary:
            adjust(-1)
        case .menu, .systemPause:
            // `oCustomNightSetButton`, custom-night back paths: `sfxClick`.
            FBAudio.shared.playSFX("sfxClick")
            onBack?()
        case .pointer(let raw, let phase):
            guard phase == .began else { return }
            let p = FBRenderer.logicalPoint(raw, logical: surface, in: viewport)
            handleTap(p)
        }
    }

    private func handleTap(_ p: CGPoint) {
        // Back button
        if CGRect(x: 10, y: 10, width: 60, height: 24).contains(p) {
            FBAudio.shared.playSFX("sfxClick")
            onBack?()
            return
        }
        // Start button; `oCustomNightSetButton` `sfxClick`.
        if CGRect(x: 520, y: 320, width: 100, height: 30).contains(p) { startNight(); return }
        // Duration row
        let listX: CGFloat = 30
        let listY: CGFloat = 60
        let rowH: CGFloat = 22
        for i in 0..<visibleRows {
            let rowIndex = scroll + i
            guard rowIndex < totalRows else { break }
            let rect = CGRect(x: listX, y: listY + CGFloat(i) * rowH, width: 580, height: rowH)
            guard rect.contains(p) else { continue }
            selected = rowIndex
            if rowIndex == chars.count {
                // duration: left half minus, right half plus
                if p.x < listX + 290 { adjust(-1) } else { adjust(1) }
            } else if rowIndex == chars.count + 1 {
                startNight()
            } else {
                if p.x < listX + 420 { adjust(-1) } else { adjust(1) }
            }
            return
        }
    }

    private func adjust(_ delta: Int) {
        let state = FBGameState.shared
        if selected == chars.count {
            let previousDuration = durationHours
            durationHours = max(1, min(9, durationHours + delta))
            state.nightSpeedup = 6.0 / Double(durationHours)
            // `oCustomNightDurationSelector`: `sfxBump`.
            if durationHours != previousDuration { FBAudio.shared.playSFX("sfxBump") }
            return
        }
        if selected == chars.count + 1 {
            if delta > 0 { startNight() }
            return
        }
        let id = chars[selected].id
        ensureAILevelsCapacity(id)
        let current = state.aiLevels[id]
        let adjusted = max(0, min(20, current + delta))
        // `oCustomNightTile` / `oCustomNightGuardSelect`: `sfxTick` on AI change.
        if adjusted != current { FBAudio.shared.playSFX("sfxTick") }
        state.aiLevels[id] = adjusted
    }

    private func startNight() {
        let state = FBGameState.shared
        // `oCustomNightSetButton`, `oCustomNightMenu`: `sfxClick`.
        FBAudio.shared.playSFX("sfxClick")
        state.night = .mode("Custom")
        state.nightSpeedup = 6.0 / Double(durationHours)
        // Ensure aiLevels is at least as large as roster.
        if let maxID = chars.map({ $0.id }).max() {
            ensureAILevelsCapacity(maxID)
        }
        state.canContinue = true
        state.save()
        onStart?()
    }

    private func ensureAILevelsCapacity(_ id: Int) {
        let state = FBGameState.shared
        if state.aiLevels.count <= id {
            state.aiLevels.append(contentsOf: repeatElement(0, count: id + 1 - state.aiLevels.count))
        }
    }

    private func ensureVisible() {
        if selected < scroll { scroll = selected }
        if selected >= scroll + visibleRows { scroll = selected - visibleRows + 1 }
        let maxScroll = max(0, totalRows - visibleRows)
        scroll = max(0, min(maxScroll, scroll))
    }

    func draw(in context: CGContext, bounds: CGRect) {
        let r = FBRenderer.fitRect(logical: surface, in: bounds)
        let sx = r.width / surface.width
        let sy = r.height / surface.height
        FBRenderer.fill(UIColor(red: 0.08, green: 0.08, blue: 0.1, alpha: 1), rect: r, context: context)

        FBRenderer.text("CUSTOM NIGHT", at: CGPoint(x: r.origin.x + 20*sx, y: r.origin.y + 16*sy), size: 18*sy, color: .white, context: context)
        FBRenderer.text("Up/Down select  Left/Right AI  Action=start", at: CGPoint(x: r.origin.x + 20*sx, y: r.origin.y + 38*sy), size: 8*sy, color: UIColor(white: 0.7, alpha: 1), context: context)

        // Back button
        let back = CGRect(x: r.origin.x + 10*sx, y: r.origin.y + 10*sy, width: 60*sx, height: 24*sy)
        FBRenderer.fill(UIColor(white: 0.2, alpha: 1), rect: back, context: context)
        FBRenderer.text("BACK", at: CGPoint(x: back.origin.x + 12*sx, y: back.origin.y + 6*sy), size: 9*sy, color: .white, context: context)

        let listX = r.origin.x + 30*sx
        let listY = r.origin.y + 60*sy
        let rowH = 22*sy
        let state = FBGameState.shared

        for i in 0..<visibleRows {
            let rowIndex = scroll + i
            guard rowIndex < totalRows else { break }
            let y = listY + CGFloat(i) * rowH
            let selectedRow = rowIndex == selected
            if selectedRow {
                FBRenderer.fill(UIColor(white: 0.22, alpha: 1), rect: CGRect(x: listX - 4*sx, y: y - 2*sy, width: 580*sx, height: rowH), context: context)
            }
            let color: UIColor = selectedRow ? .white : UIColor(white: 0.8, alpha: 1)

            if rowIndex < chars.count {
                let info = chars[rowIndex]
                let ai = (state.aiLevels.count > info.id) ? state.aiLevels[info.id] : 0
                let label = String(format: "%2d. %-24@  AI: %2d", info.id, info.name as NSString, ai)
                FBRenderer.text(label, at: CGPoint(x: listX, y: y), size: 9*sy, color: color, context: context)
            } else if rowIndex == chars.count {
                FBRenderer.text("Duration: \(durationHours) hour(s)  (NightSpeedup \(String(format: "%.2f", 6.0/Double(durationHours))))", at: CGPoint(x: listX, y: y), size: 9*sy, color: color, context: context)
            } else {
                FBRenderer.fill(UIColor(red: 0.2, green: 0.45, blue: 0.2, alpha: 1), rect: CGRect(x: listX, y: y - 2*sy, width: 100*sx, height: rowH), context: context)
                FBRenderer.text("START NIGHT", at: CGPoint(x: listX + 8*sx, y: y), size: 10*sy, color: .white, context: context)
            }
        }

        // Scroll indicator
        let maxScroll = max(0, totalRows - visibleRows)
        if maxScroll > 0 {
            let barH = 220*sy
            let barY = listY
            let barX = r.origin.x + 620*sx
            FBRenderer.fill(UIColor(white: 0.15, alpha: 1), rect: CGRect(x: barX, y: barY, width: 4*sx, height: barH), context: context)
            let thumbH = max(20*sy, barH * CGFloat(visibleRows) / CGFloat(totalRows))
            let thumbY = barY + (barH - thumbH) * CGFloat(scroll) / CGFloat(maxScroll)
            FBRenderer.fill(UIColor(white: 0.6, alpha: 1), rect: CGRect(x: barX, y: thumbY, width: 4*sx, height: thumbH), context: context)
        }

        // Footer
        FBRenderer.text("Simplified custom night. Challenge presets not ported.", at: CGPoint(x: r.origin.x + 20*sx, y: r.origin.y + 338*sy), size: 7*sy, color: UIColor(white: 0.55, alpha: 1), context: context)
    }
}
