// Draws the app icon: a cyclist in front of activity bars, with dotted cut lines and
// small scissors trimming off the faded outer bars. Everything is our own strokes and
// shapes: no SF Symbols or font glyphs, which Apple's license forbids in app icons.
//
// usage (from the repo root): swift scripts/make-icon.swift [out.png]
// Writes a 1024×1024 PNG with no alpha channel (the App Store rejects alpha) to
// Sources/Assets.xcassets/AppIcon.appiconset/icon.png, or to out.png if given.
import AppKit

let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let out = CommandLine.arguments.count > 1
    ? URL(fileURLWithPath: CommandLine.arguments[1])
    : repo.appendingPathComponent("Sources/Assets.xcassets/AppIcon.appiconset/icon.png")

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor { NSColor(red: r, green: g, blue: b, alpha: a) }
let top = rgb(0.00, 0.48, 1.00), bottom = rgb(0.20, 0.25, 0.85)

typealias Pt = (CGFloat, CGFloat)
func line(_ pts: [Pt], _ w: CGFloat) {
    let b = NSBezierPath()
    b.move(to: NSPoint(x: pts[0].0, y: pts[0].1))
    for p in pts.dropFirst() { b.line(to: NSPoint(x: p.0, y: p.1)) }
    b.lineWidth = w; b.lineCapStyle = .round; b.lineJoinStyle = .round
    b.stroke()
}
func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)).fill() }

// The cyclist: round-capped strokes (width > 0) and filled shapes (width 0).
// A rider in a tuck whose body is the frame; drawn at 1.18× about (512, 500).
func stroke(_ pts: [Pt], _ w: CGFloat) -> (CGPath, CGFloat) {
    let p = CGMutablePath(); p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) }); return (p, w)
}
func circle(_ c: Pt, _ r: CGFloat, _ w: CGFloat) -> (CGPath, CGFloat) {
    (CGPath(ellipseIn: CGRect(x: c.0 - r, y: c.1 - r, width: 2 * r, height: 2 * r), transform: nil), w)
}
func R(_ x: CGFloat, _ y: CGFloat) -> Pt { (512 + (x - 512) * 1.18, 500 + (y - 500) * 1.18) }
let hip = R(458, 560), shoulder = R(570, 600)
let cyclist: [(CGPath, CGFloat)] = [
    circle(R(410, 432), 72 * 1.18, 26), circle(R(614, 432), 72 * 1.18, 26),   // wheels
    stroke([hip, R(410, 432)], 26),                                         // seat stay
    stroke([R(604, 532), R(614, 432)], 26),                                 // fork
    stroke([hip, R(548, 516), R(508, 436)], 46),                            // leg
    stroke([shoulder, R(604, 532)], 34),                                    // arm
    stroke([hip, shoulder], 62),                                            // torso
    circle(R(628, 650), 46, 0),                                             // head
]

/// Repaints the background gradient in a band around the figure so it separates from
/// the bars, then draws the figure in white.
func drawFigure(_ parts: [(CGPath, CGFloat)], halo: CGFloat, gradient: NSGradient) {
    let ctx = NSGraphicsContext.current!.cgContext
    for (p, w) in parts {
        ctx.saveGState()
        ctx.addPath(p); ctx.setLineWidth(w + halo); ctx.setLineCap(.round); ctx.setLineJoin(.round)
        ctx.replacePathWithStrokedPath()
        if w == 0 { ctx.addPath(p) }   // filled shapes clip their interior too
        ctx.clip()
        gradient.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024), angle: -90)
        ctx.restoreGState()
    }
    ctx.setFillColor(.white); ctx.setStrokeColor(.white); ctx.setLineCap(.round); ctx.setLineJoin(.round)
    for (p, w) in parts {
        ctx.addPath(p)
        if w == 0 { ctx.fillPath() } else { ctx.setLineWidth(w); ctx.strokePath() }
    }
}

/// Small scissors pointing up the cut line, blades open around it, finger rings below.
func scissors(x: CGFloat, pivotY y: CGFloat) {
    for side in [CGFloat(-1), 1] {
        let open: CGFloat = 0.28, ring: CGFloat = 0.62
        line([(x - side * sin(open) * 9, y - cos(open) * 9), (x + side * sin(open) * 58, y + cos(open) * 58)], 12)  // blade
        line([(x, y), (x - side * sin(ring) * 30, y - cos(ring) * 30)], 10)                                         // shank
        let rc = (x - side * sin(ring) * 48, y - cos(ring) * 48)
        let o = NSBezierPath(ovalIn: NSRect(x: rc.0 - 16, y: rc.1 - 16, width: 32, height: 32))
        o.lineWidth = 10; o.stroke()                                                                                 // finger ring
    }
}

/// Draws in a 1024×1024 space with y up.
func drawIcon() {
    let background = NSGradient(starting: top, ending: bottom)!
    background.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024), angle: -90)

    // Bars: the middle five are kept, the outer two are trimmed away.
    let heights: [CGFloat] = [190, 260, 340, 280, 400, 320, 220]
    let bw: CGFloat = 66, gap: CGFloat = 70, x0 = (1024 - (7 * bw + 6 * gap)) / 2, base: CGFloat = 316
    for (i, h) in heights.enumerated() {
        rgb(1, 1, 1, (1...5).contains(i) ? 0.42 : 0.16).set()
        NSBezierPath(roundedRect: NSRect(x: x0 + CGFloat(i) * (bw + gap), y: base, width: bw, height: h), xRadius: 18, yRadius: 18).fill()
    }

    // Cut lines in the gaps either side of the kept bars, with scissors at the bottom.
    NSColor.white.set()
    for x in [x0 + bw + gap / 2, x0 + 6 * bw + 5 * gap + gap / 2] {
        for y in stride(from: CGFloat(320), through: 770, by: 30) { dot(x, y, 8) }
        scissors(x: x, pivotY: 258)
    }

    drawFigure(cyclist, halo: 28, gradient: background)
}

// Opaque RGB context, so the PNG has no alpha channel.
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
drawIcon()
let dest = CGImageDestinationCreateWithURL(out as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
precondition(CGImageDestinationFinalize(dest), "couldn't write \(out.path)")
print(out.path)
