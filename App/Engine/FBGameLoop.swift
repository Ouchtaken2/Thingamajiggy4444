import Foundation
import QuartzCore

/// Fixed-timestep loop matching GameMaker's 60 Hz step model. Rendering is
/// decoupled so a slow frame never changes game speed.
final class FBGameLoop {
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var accumulator: TimeInterval = 0
    private let step: TimeInterval = 1.0 / 60.0
    private let maximumFrame: TimeInterval = 0.25

    var onStep: ((TimeInterval) -> Void)?
    var onRender: (() -> Void)?

    func start() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
        lastTimestamp = 0
    }

    func stop() {
        displayLink?.invalidate()
        displayLink = nil
        accumulator = 0
        lastTimestamp = 0
    }

    @objc private func tick(_ link: CADisplayLink) {
        if lastTimestamp == 0 {
            lastTimestamp = link.timestamp
            onRender?()
            return
        }
        var frame = link.timestamp - lastTimestamp
        lastTimestamp = link.timestamp
        if frame > maximumFrame { frame = maximumFrame }
        accumulator += frame

        var steps = 0
        while accumulator >= step {
            onStep?(step)
            accumulator -= step
            steps += 1
            if steps > 8 { accumulator = 0; break }
        }
        if steps > 0 { onRender?() }
    }
}
