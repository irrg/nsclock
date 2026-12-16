import CoreGraphics
import CoreText
import Foundation

struct ClockStyle {
    /// Draw the blue housing with the aluminium bevel around the face.
    var showFrame = true
    /// Draw the diamond "TN" maker's mark below the centre.
    var showLogo = false
    /// Black face with white markers/hands instead of white with black.
    var inverted = false
}

private func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}

private func gray(_ w: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: w, green: w, blue: w, alpha: a)
}

/// Draws the clock with Core Graphics in a y-up coordinate system
/// (an unflipped NSView or a plain CGBitmapContext).
///
/// All face geometry is expressed in units of R, the outer radius of the
/// marker ring, measured from the reference photo of the TN/NS clock.
enum ClockRenderer {

    // MARK: Proportions

    /// R as a fraction of the square face's side: the markers almost touch the edge.
    static let markerRadiusRatio: CGFloat = 0.488
    /// Aluminium bevel width, as a fraction of the face side.
    static let bevelRatio: CGFloat = 0.055
    /// Blue housing width, as a fraction of the face side.
    static let housingRatio: CGFloat = 0.13
    /// Outer corner radius of the housing, as a fraction of the face side.
    static let housingCornerRatio: CGFloat = 0.13

    // Markers (units of R)
    static let hourMarkerLength: CGFloat = 0.30
    static let hourMarkerWidth: CGFloat = 0.072
    static let minuteMarkerLength: CGFloat = 0.105
    static let minuteMarkerWidth: CGFloat = 0.034

    // MARK: Colours

    static let signalRed = rgb(0.85, 0.22, 0.19)
    /// NS Blue, #003082.
    static let housingBlue = rgb(0, 48.0 / 255, 130.0 / 255)
    static let bevelGray = gray(0.84)

    // MARK: Entry point

    /// `bounds` is filled with the background; the clock is sized and centred
    /// in `layout` (defaults to `bounds`), e.g. the screen area below a notch.
    static func draw(in ctx: CGContext, bounds: CGRect, layout: CGRect? = nil,
                     angles: HandAngles, style: ClockStyle) {
        let ink = style.inverted ? gray(0.82) : gray(0.06)
        let face = style.inverted ? gray(0) : gray(1.0)

        let area = layout ?? bounds
        let side = min(area.width, area.height)
        let center = CGPoint(x: area.midX, y: area.midY)
        let faceSide: CGFloat

        if style.showFrame {
            let outer = side * 0.688   // 80% of the original 0.86
            faceSide = outer / (1 + 2 * (bevelRatio + housingRatio))
            ctx.setFillColor(gray(0))
            ctx.fill(bounds)
            drawHousing(in: ctx, center: center, faceSide: faceSide, face: face, inverted: style.inverted)
        } else {
            faceSide = side * 0.736   // 80% of the original 0.92
            ctx.setFillColor(face)
            ctx.fill(bounds)
        }

        let R = faceSide * markerRadiusRatio

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        drawMarkers(in: ctx, R: R, ink: ink)
        if style.showLogo {
            drawLogo(in: ctx, R: R, ink: ink)
        }
        drawHands(in: ctx, R: R, angles: angles, ink: ink, inverted: style.inverted)
        ctx.restoreGState()
    }

    // MARK: Housing

    private static func drawHousing(in ctx: CGContext, center: CGPoint, faceSide S: CGFloat,
                                    face: CGColor, inverted: Bool) {
        let faceRect = CGRect(x: center.x - S / 2, y: center.y - S / 2, width: S, height: S)
        let bevelRect = faceRect.insetBy(dx: -bevelRatio * S, dy: -bevelRatio * S)
        let outerRect = faceRect.insetBy(dx: -(bevelRatio + housingRatio) * S,
                                         dy: -(bevelRatio + housingRatio) * S)
        let corner = housingCornerRatio * S

        // Flat shapes only: blue housing, aluminium surround, face.
        ctx.addPath(CGPath(roundedRect: outerRect, cornerWidth: corner, cornerHeight: corner, transform: nil))
        ctx.setFillColor(housingBlue)
        ctx.fillPath()

        ctx.setFillColor(bevelGray)
        ctx.fill(bevelRect)

        ctx.setFillColor(face)
        ctx.fill(faceRect)
    }

    // MARK: Face

    private static func drawMarkers(in ctx: CGContext, R: CGFloat, ink: CGColor) {
        ctx.setFillColor(ink)
        for i in 0..<60 {
            let isHour = i % 5 == 0
            let length = (isHour ? hourMarkerLength : minuteMarkerLength) * R
            let width = (isHour ? hourMarkerWidth : minuteMarkerWidth) * R
            ctx.saveGState()
            ctx.rotate(by: -CGFloat(i) * .pi / 30)
            ctx.fill(CGRect(x: -width / 2, y: R - length, width: width, height: length))
            ctx.restoreGState()
        }
    }

    /// The diamond "TN" mark of Telefonbau und Normalzeit, who built the clocks.
    private static func drawLogo(in ctx: CGContext, R: CGFloat, ink: CGColor) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: -0.46 * R)

        let hw = 0.125 * R, hh = 0.078 * R
        ctx.move(to: CGPoint(x: -hw, y: 0))
        ctx.addLine(to: CGPoint(x: 0, y: hh))
        ctx.addLine(to: CGPoint(x: hw, y: 0))
        ctx.addLine(to: CGPoint(x: 0, y: -hh))
        ctx.closePath()
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(0.014 * R)
        ctx.setLineJoin(.round)
        ctx.strokePath()

        let font = CTFontCreateWithName("Helvetica-Bold" as CFString, 0.092 * R, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink,
            NSAttributedString.Key(kCTKernAttributeName as String): -0.012 * R,
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "TN", attributes: attrs))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        let cap = CTFontGetCapHeight(font)
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: -width / 2, y: -cap / 2)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    // MARK: Hands

    private static func drawHands(in ctx: CGContext, R: CGFloat, angles: HandAngles,
                                  ink: CGColor, inverted: Bool) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0.004 * R, height: -0.007 * R), blur: 0.014 * R,
                      color: gray(0, inverted ? 0.5 : 0.18))

        // Hour hand: broad, tapering, blunt point.
        ctx.saveGState()
        ctx.rotate(by: -CGFloat(angles.hour) * .pi / 180)
        ctx.setFillColor(ink)
        straightHand(in: ctx, tail: -0.18 * R, width: 0.092 * R,
                     shoulder: 0.48 * R, tipWidth: 0.092 * R, tip: 0.575 * R)
        ctx.restoreGState()

        // Minute hand: long and slimmer, reaching into the minute markers.
        ctx.saveGState()
        ctx.rotate(by: -CGFloat(angles.minute) * .pi / 180)
        ctx.setFillColor(ink)
        minuteHand(in: ctx, R: R)
        ctx.fillPath()
        ctx.restoreGState()

        // Second hand: red, with the open disc two-thirds of the way out.
        ctx.saveGState()
        ctx.rotate(by: -CGFloat(angles.second) * .pi / 180)
        let ringY = 0.54 * R, ringOuter = 0.125 * R, ringInner = 0.052 * R
        let inner = 0.026 * R, outer = 0.021 * R
        // Clip away the hole so whatever is underneath shows through.
        let hole = CGRect(x: -ringInner, y: ringY - ringInner, width: 2 * ringInner, height: 2 * ringInner)
        let everything = CGRect(x: -2 * R, y: -2 * R, width: 4 * R, height: 4 * R)
        ctx.addRect(everything)
        ctx.addEllipse(in: hole)
        ctx.clip(using: .evenOdd)
        ctx.setFillColor(signalRed)
        let path = CGMutablePath()
        path.addRect(CGRect(x: -inner / 2, y: -0.28 * R, width: inner, height: 0.28 * R + ringY))
        path.addRect(CGRect(x: -outer / 2, y: ringY, width: outer, height: 0.985 * R - ringY))
        path.addEllipse(in: CGRect(x: -ringOuter, y: ringY - ringOuter, width: 2 * ringOuter, height: 2 * ringOuter))
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.restoreGState()
    }

    /// Adds the minute hand's outline (full length, reaching into the minute
    /// marks) to the current path without filling it.
    private static func minuteHand(in ctx: CGContext, R: CGFloat) {
        let w = 0.068 * R
        ctx.addLines(between: [
            CGPoint(x: -w / 2, y: -0.24 * R),
            CGPoint(x: w / 2, y: -0.24 * R),
            CGPoint(x: w / 2, y: 0.925 * R),
            CGPoint(x: 0, y: 0.985 * R),
            CGPoint(x: -w / 2, y: 0.925 * R),
        ])
        ctx.closePath()
    }

    /// A parallel-sided hand with a square tail. At `shoulder` the edges step
    /// in to `tipWidth` (equal to `width` for no step), then run to a point.
    private static func straightHand(in ctx: CGContext, tail: CGFloat, width: CGFloat,
                                     shoulder: CGFloat, tipWidth: CGFloat, tip: CGFloat) {
        ctx.addLines(between: [
            CGPoint(x: -width / 2, y: tail),
            CGPoint(x: width / 2, y: tail),
            CGPoint(x: width / 2, y: shoulder),
            CGPoint(x: tipWidth / 2, y: shoulder),
            CGPoint(x: 0, y: tip),
            CGPoint(x: -tipWidth / 2, y: shoulder),
            CGPoint(x: -width / 2, y: shoulder),
        ])
        ctx.closePath()
        ctx.fillPath()
    }
}
