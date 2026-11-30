// Renders the app icon: the cyclist inside a trim frame.
// usage: swift scripts/make-icon.swift <outdir> → combo-<id>.png (1024) + combo-sheet.png
// The app uses variant 1, copied to Sources/Assets.xcassets/AppIcon.appiconset/icon.png.
import AppKit

let out = CommandLine.arguments[1]
let blue = (NSColor(red: 0.00, green: 0.48, blue: 1.00, alpha: 1), NSColor(red: 0.20, green: 0.25, blue: 0.85, alpha: 1))
let purple = (NSColor(red: 0.69, green: 0.32, blue: 0.87, alpha: 1), NSColor(red: 0.45, green: 0.20, blue: 0.75, alpha: 1))
let green = (NSColor(red: 0.20, green: 0.78, blue: 0.35, alpha: 1), NSColor(red: 0.10, green: 0.55, blue: 0.25, alpha: 1))
// id, colors, inward arrows outside the frame?
let variants: [(String, (NSColor, NSColor), Bool, String)] = [
    ("1", blue, true, "blue, arrows"),
    ("2", purple, true, "purple, arrows"),
    ("3", blue, false, "blue, no arrows"),
    ("4", green, true, "green, arrows"),
]

func bitmap(_ w: Int, _ h: Int, _ draw: () -> Void) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

/// Draws in a 1024-unit design space scaled into r.
func drawIcon(_ c: (NSColor, NSColor), arrows: Bool, in r: NSRect) {
    NSGradient(starting: c.0, ending: c.1)!.draw(in: r, angle: -90)
    let k = r.width / 1024
    func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect {
        NSRect(x: r.minX + x * k, y: r.minY + y * k, width: w * k, height: h * k)
    }
    func P(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: r.minX + x * k, y: r.minY + y * k) }
    NSColor.white.set()

    // Trim frame: thick side handles, thinner top/bottom edges (like a video trim bar).
    let fx: CGFloat = arrows ? 236 : 176, fw: CGFloat = 1024 - 2 * fx
    let fy: CGFloat = 282, fh: CGFloat = 460
    let handle: CGFloat = 64, edge: CGFloat = 26
    let outer = NSBezierPath(roundedRect: R(fx, fy, fw, fh), xRadius: 48 * k, yRadius: 48 * k)
    let inner = NSBezierPath(roundedRect: R(fx + handle, fy + edge, fw - 2 * handle, fh - 2 * edge), xRadius: 14 * k, yRadius: 14 * k)
    outer.append(inner.reversed)
    outer.fill()
    // Grip notches in the handles, in the background colour.
    c.1.withAlphaComponent(0.55).set()
    for hx in [fx + handle / 2, fx + fw - handle / 2] {
        NSBezierPath(roundedRect: R(hx - 6, fy + fh / 2 - 60, 12, 120), xRadius: 6 * k, yRadius: 6 * k).fill()
    }
    NSColor.white.set()

    if arrows {
        for (tipX, dir) in [(fx - 34, CGFloat(1)), (1024 - fx + 34, CGFloat(-1))] {
            let p = NSBezierPath()
            p.move(to: P(tipX, 512)); p.line(to: P(tipX - dir * 92, 512 + 62)); p.line(to: P(tipX - dir * 92, 512 - 62)); p.close()
            p.lineJoinStyle = .round; p.lineWidth = 20 * k
            p.fill(); p.stroke()
        }
    }

    // Cyclist inside the frame.
    let cfg = NSImage.SymbolConfiguration(pointSize: 400, weight: .semibold).applying(.init(paletteColors: [.white]))
    if let img = NSImage(systemSymbolName: "figure.outdoor.cycle", accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
        let iw = fw - 2 * handle, ih = fh - 2 * edge
        let s = img.size, scale = min(iw * 0.9 / s.width, ih * 0.9 / s.height)
        let w = s.width * scale, h = s.height * scale
        img.draw(in: R(512 - w / 2, 512 - h / 2, w, h))
    }
}

for (id, c, arrows, _) in variants {
    try! bitmap(1024, 1024) { drawIcon(c, arrows: arrows, in: NSRect(x: 0, y: 0, width: 1024, height: 1024)) }
        .write(to: URL(fileURLWithPath: "\(out)/combo-\(id).png"))
}

let tile: CGFloat = 220, pad: CGFloat = 40, label: CGFloat = 50, small: CGFloat = 60
let cols = variants.count
let W = CGFloat(cols) * (tile + pad) + pad, H = tile + small + pad * 3 + label
try! bitmap(Int(W), Int(H)) {
    NSColor.white.setFill(); NSRect(x: 0, y: 0, width: W, height: H).fill()
    for (i, (id, c, arrows, name)) in variants.enumerated() {
        let x = pad + CGFloat(i) * (tile + pad)
        let rect = NSRect(x: x, y: H - pad - tile, width: tile, height: tile)
        for (rr, rad) in [(rect, tile * 0.225), (NSRect(x: x + (tile - small) / 2, y: rect.minY - label - small, width: small, height: small), small * 0.225)] {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(roundedRect: rr, xRadius: rad, yRadius: rad).addClip()
            drawIcon(c, arrows: arrows, in: rr)
            NSGraphicsContext.restoreGraphicsState()
        }
        let text = "\(id)  \(name)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 19, weight: .medium), .foregroundColor: NSColor.black]
        let ts = text.size(withAttributes: attrs)
        text.draw(at: NSPoint(x: x + (tile - ts.width) / 2, y: rect.minY - 36), withAttributes: attrs)
    }
}.write(to: URL(fileURLWithPath: "\(out)/combo-sheet.png"))
