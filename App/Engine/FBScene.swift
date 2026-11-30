import UIKit

/// A scene owns one self-contained slice of the game: update, draw, input.
/// Scenes never talk to UIKit controls directly; the host converts touches to
/// `FBAction` values first, which keeps the port testable and platform-agnostic.
protocol FBScene: AnyObject {
    var title: String { get }
    /// View bounds in points, refreshed by the host before each render pass.
    /// Scenes use it to map touches back onto their logical surface.
    var viewport: CGRect { get set }
    func update(_ dt: TimeInterval)
    func draw(in context: CGContext, bounds: CGRect)
    func perform(_ action: FBAction)
    func suspend()
    func resume()
}

enum FBAction: Hashable {
    case up, down, left, right
    case primary, secondary, extra, menu
    case pointer(CGPoint, FBPointerPhase)
    case systemPause
}

enum FBPointerPhase: Hashable {
    case began, moved, ended, cancelled
}
