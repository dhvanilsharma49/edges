// Draws the app icon: swift tools/icon.swift out.png
import AppKit

let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}
func round(_ r: NSRect, _ radius: CGFloat) -> NSBezierPath { NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius) }
func glow(_ color: NSColor, _ blur: CGFloat, _ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow(); s.shadowColor = color; s.shadowBlurRadius = blur; s.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

// Tile, on Apple's 824 pt grid.
let tile = round(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
glow(rgb(0, 0, 0, 0.35), 30) { rgb(30, 26, 30).setFill(); tile.fill() }
NSGradient(starting: rgb(58, 44, 46), ending: rgb(16, 24, 30))!.draw(in: tile, angle: -60)

// Trackpad.
let pad = NSRect(x: 212, y: 282, width: 600, height: 460)
NSGradient(starting: rgb(255, 255, 255, 0.16), ending: rgb(255, 255, 255, 0.05))!.draw(in: round(pad, 72), angle: -90)
rgb(255, 255, 255, 0.22).setStroke()
let rim = round(pad.insetBy(dx: 3, dy: 3), 69); rim.lineWidth = 6; rim.stroke()

// Lit edges: orange on the left, teal on the right.
func edge(_ x: CGFloat, _ height: CGFloat, _ top: NSColor, _ bottom: NSColor) {
    let bar = round(NSRect(x: x, y: 330, width: 54, height: height), 27)
    glow(bottom.withAlphaComponent(0.85), 45) { bottom.setFill(); bar.fill() }
    NSGradient(starting: top, ending: bottom)!.draw(in: bar, angle: -90)
}
edge(250, 300, rgb(255, 196, 112), rgb(240, 112, 58))
edge(720, 364, rgb(150, 240, 228), rgb(24, 168, 172))

// A fingertip sliding the right edge.
let finger = NSBezierPath(ovalIn: NSRect(x: 690, y: 548, width: 114, height: 114))
glow(rgb(0, 0, 0, 0.45), 24) { NSColor.white.setFill(); finger.fill() }

try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
