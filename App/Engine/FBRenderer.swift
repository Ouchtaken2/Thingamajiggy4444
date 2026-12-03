import UIKit

/// Pixel-oriented drawing helpers. The port renders at a fixed logical surface
/// size and scales with integer factors to keep the GameMaker look crisp.
enum FBRenderer {

    static func fitRect(logical: CGSize, in bounds: CGRect) -> CGRect {
        guard logical.width > 0, logical.height > 0 else { return bounds }
        let scale = min(bounds.width / logical.width, bounds.height / logical.height)
        let width = logical.width * scale
        let height = logical.height * scale
        return CGRect(
            x: bounds.midX - width / 2,
            y: bounds.midY - height / 2,
            width: width,
            height: height
        )
    }

    static func draw(_ image: UIImage, in rect: CGRect, context: CGContext) {
        context.saveGState()
        context.interpolationQuality = .none
        image.draw(in: rect.integral)
        context.restoreGState()
    }

    /// Draw with Core Graphics alpha, used for the fading vent-eye overlay.
    static func draw(_ image: UIImage, in rect: CGRect, alpha: CGFloat, context: CGContext) {
        context.saveGState()
        context.setAlpha(max(0, min(1, alpha)))
        context.interpolationQuality = .none
        image.draw(in: rect.integral)
        context.restoreGState()
    }

    /// Draw with alpha and an optional horizontal mirror. The Withered Freddy
    /// parts use the GML `image_xscale = Direction` trick.
    static func draw(_ image: UIImage, in rect: CGRect, alpha: CGFloat,
                     flippedHorizontally: Bool, context: CGContext) {
        guard flippedHorizontally else {
            draw(image, in: rect, alpha: alpha, context: context)
            return
        }
        context.saveGState()
        context.setAlpha(max(0, min(1, alpha)))
        context.interpolationQuality = .none
        context.translateBy(x: rect.midX, y: 0)
        context.scaleBy(x: -1, y: 1)
        context.translateBy(x: -rect.midX, y: 0)
        image.draw(in: rect.integral)
        context.restoreGState()
    }

    /// Converts a touch in view coordinates back into the scene's logical
    /// surface so hit testing stays correct at any screen size.
    static func logicalPoint(_ point: CGPoint, logical: CGSize, in bounds: CGRect) -> CGPoint {
        let frame = fitRect(logical: logical, in: bounds)
        guard frame.width > 0, frame.height > 0 else { return point }
        return CGPoint(
            x: (point.x - frame.origin.x) * logical.width / frame.width,
            y: (point.y - frame.origin.y) * logical.height / frame.height
        )
    }

    static func fill(_ color: UIColor, rect: CGRect, context: CGContext) {
        color.setFill()
        context.fill(rect.integral)
    }

    static func stroke(_ color: UIColor, rect: CGRect, width: CGFloat = 1, context: CGContext) {
        color.setStroke()
        context.setLineWidth(width)
        context.stroke(rect.integral.insetBy(dx: 0.5, dy: 0.5))
    }

    static func text(
        _ value: String,
        at point: CGPoint,
        size: CGFloat,
        color: UIColor,
        align: NSTextAlignment = .left,
        context: CGContext
    ) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedSystemFont(ofSize: size, weight: .bold),
            .foregroundColor: color
        ]
        let str = NSString(string: value)
        var drawPoint = point
        if align != .left {
            let w = str.size(withAttributes: attrs).width
            if align == .right { drawPoint.x -= w }
            else if align == .center { drawPoint.x -= w / 2 }
        }
        str.draw(at: drawPoint, withAttributes: attrs)
    }
}
