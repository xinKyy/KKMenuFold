import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        let context = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = context
        let factor = CGFloat(pixels) / 1024
        context.cgContext.scaleBy(x: factor, y: factor)
        let tile = NSBezierPath(roundedRect: NSRect(x: 94, y: 94, width: 836, height: 836),
                                xRadius: 185, yRadius: 185)
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -13)
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.24)
        shadow.shadowBlurRadius = 25
        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        NSColor.systemBlue.setFill()
        tile.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(starting: NSColor(srgbRed: 0.06, green: 0.24, blue: 0.76, alpha: 1),
                   ending: NSColor(srgbRed: 0.22, green: 0.74, blue: 1, alpha: 1))!.draw(in: tile, angle: 65)
        let strip = NSBezierPath(roundedRect: NSRect(x: 166, y: 345, width: 692, height: 334),
                                 xRadius: 112, yRadius: 112)
        NSColor(srgbRed: 0.04, green: 0.15, blue: 0.44, alpha: 0.75).setFill()
        strip.fill()
        for (i, x) in [269, 381, 493].enumerated() {
            NSColor(srgbRed: 0.49, green: 1, blue: 0.87, alpha: 0.45 + CGFloat(i) * 0.27).setFill()
            NSBezierPath(ovalIn: NSRect(x: x - 41, y: 471, width: 82, height: 82)).fill()
        }
        NSColor.white.setStroke()
        let arrow = NSBezierPath()
        arrow.move(to: NSPoint(x: 652, y: 424))
        arrow.line(to: NSPoint(x: 742, y: 512))
        arrow.line(to: NSPoint(x: 652, y: 600))
        arrow.lineWidth = 60
        arrow.lineCapStyle = .round
        arrow.lineJoinStyle = .round
        arrow.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
