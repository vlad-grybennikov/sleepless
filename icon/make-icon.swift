// Renders the Sleepless app icon: a night-sky squircle with a warm coffee cup and a crescent moon.
// Usage: swift icon/make-icon.swift icon/AppIcon.icns
import AppKit

let canvas: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func symbol(_ name: String, size: CGFloat, weight: NSFont.Weight, color c: NSColor) -> NSImage {
    let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
        .applying(NSImage.SymbolConfiguration(paletteColors: [c]))
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)!.withSymbolConfiguration(config)!
}

// macOS icon grid: 824×824 body centred on a 1024 canvas.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

// Soft drop shadow.
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.shadowBlurRadius = 28
shadow.set()
color(0x1B1640).setFill()
shape.fill()
NSGraphicsContext.restoreGraphicsState()

// Night-sky gradient.
NSGradient(colors: [color(0x2E2A7A), color(0x16123A)])!.draw(in: shape, angle: -90)

// Stars.
NSGraphicsContext.saveGraphicsState()
shape.addClip()
for (x, y, r, a) in [(250.0, 760.0, 7.0, 0.9), (330, 840, 4, 0.6), (430, 720, 5, 0.7), (190, 600, 4, 0.5),
                     (560, 830, 6, 0.8), (800, 560, 4, 0.5), (690, 870, 3, 0.5), (300, 500, 3, 0.4)] {
    color(0xFFFFFF, CGFloat(a)).setFill()
    NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill()
}
NSGraphicsContext.restoreGraphicsState()

// Crescent moon, top right.
let moon = symbol("moon.fill", size: 150, weight: .regular, color: color(0xFFE29A))
moon.draw(in: NSRect(x: 650, y: 650, width: moon.size.width, height: moon.size.height))

// Steaming cup, centre-bottom.
let cup = symbol("cup.and.heat.waves.fill", size: 385, weight: .regular, color: color(0xFFF4E0))
let cupRect = NSRect(x: (canvas - cup.size.width) / 2 - 20, y: 185, width: cup.size.width, height: cup.size.height)
cup.draw(in: cupRect)

NSGraphicsContext.restoreGraphicsState()

// Write an .iconset at every required size, then pack it into .icns.
let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.icns")
let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon-\(getpid()).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
let full = NSImage(size: NSSize(width: canvas, height: canvas))
full.addRepresentation(rep)
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = base * scale
        let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                                 samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                 bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
        NSGraphicsContext.current?.imageInterpolation = .high
        full.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
        NSGraphicsContext.restoreGraphicsState()
        let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
        try r.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
    }
}
try rep.representation(using: .png, properties: [:])!.write(to: out.deletingPathExtension().appendingPathExtension("png"))
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", out.path]
try p.run()
p.waitUntilExit()
try? FileManager.default.removeItem(at: iconset)
print("Wrote \(out.path)")
