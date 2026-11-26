// Generates Resources/AppIcon.icns. Run: swift Tools/make-icon.swift
import AppKit

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

func rr(_ r: NSRect, _ radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: r, xRadius: radius, yRadius: radius)
}

/// Draws the icon on a 1024×1024 canvas.
func draw() {
    // Background squircle
    let bg = rr(NSRect(x: 100, y: 100, width: 824, height: 824), 186)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowOffset = NSSize(width: 0, height: -14)
    shadow.shadowBlurRadius = 28
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.30)
    shadow.set()
    color(0x4A5BFF).setFill()
    bg.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(0x8B5CFF), ending: color(0x1F9BFF))!.draw(in: bg, angle: -50)

    // Gloss
    NSGraphicsContext.saveGraphicsState()
    bg.addClip()
    NSGradient(starting: NSColor.white.withAlphaComponent(0.22), ending: NSColor.white.withAlphaComponent(0))!
        .draw(in: NSRect(x: 100, y: 520, width: 824, height: 404), angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // Back card (history)
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: 512, yBy: 480)
    t.rotate(byDegrees: -9)
    t.translateX(by: -512, yBy: -480)
    t.concat()
    NSColor.white.withAlphaComponent(0.42).setFill()
    rr(NSRect(x: 292, y: 215, width: 440, height: 540), 58).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Board
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowOffset = NSSize(width: 0, height: -10)
    s.shadowBlurRadius = 24
    s.shadowColor = color(0x1B1F6B, 0.35)
    s.set()
    NSColor.white.setFill()
    rr(NSRect(x: 292, y: 215, width: 440, height: 540), 58).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Lines
    color(0x5B63FF, 0.92).setFill()
    rr(NSRect(x: 360, y: 575, width: 304, height: 34), 17).fill()
    rr(NSRect(x: 360, y: 495, width: 304, height: 34), 17).fill()
    rr(NSRect(x: 360, y: 415, width: 190, height: 34), 17).fill()
    color(0x1FA2FF, 0.95).setFill()
    NSBezierPath(ovalIn: NSRect(x: 360, y: 325, width: 34, height: 34)).fill()
    rr(NSRect(x: 412, y: 325, width: 120, height: 34), 17).fill()

    // Clip
    color(0x232A6E).setFill()
    rr(NSRect(x: 400, y: 715, width: 224, height: 104), 34).fill()
    color(0x3A43A8).setFill()
    rr(NSRect(x: 436, y: 745, width: 152, height: 44), 22).fill()
}

func png(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    let k = CGFloat(size) / 1024
    let t = NSAffineTransform()
    t.scaleX(by: k, yBy: k)
    t.concat()
    draw()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
let out = root.appendingPathComponent("Resources")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

for base in [16, 32, 128, 256, 512] {
    try png(size: base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try png(size: base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try png(size: 1024).write(to: out.appendingPathComponent("AppIcon-1024.png"))

let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", out.appendingPathComponent("AppIcon.icns").path]
try p.run()
p.waitUntilExit()
print("Wrote Resources/AppIcon.icns (status \(p.terminationStatus))")
