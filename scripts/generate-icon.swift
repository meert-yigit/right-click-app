import Cocoa

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate-icon.swift <output.iconset>\n", stderr)
    exit(1)
}

let outputDir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

let specs: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func renderIcon(pixels: Int) -> Data {
    let size = CGFloat(pixels)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high

    let inset = size * 0.10
    let bodyRect = NSRect(x: inset, y: inset, width: size - inset * 2.0, height: size - inset * 2.0)
    let cornerRadius = bodyRect.width * 0.225
    let squircle = NSBezierPath(roundedRect: bodyRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Subtle drop shadow under the squircle
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(deviceWhite: 0.0, alpha: 0.28)
    shadow.shadowOffset = NSSize(width: 0, height: -size * 0.018)
    shadow.shadowBlurRadius = size * 0.032
    shadow.set()
    NSColor.black.setFill()
    squircle.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Ocean-blue gradient (#0A84FF -> #0055D4)
    NSGraphicsContext.saveGraphicsState()
    squircle.addClip()
    let topColor = NSColor(srgbRed: 10.0 / 255.0, green: 132.0 / 255.0, blue: 1.0, alpha: 1.0)
    let bottomColor = NSColor(srgbRed: 0.0, green: 85.0 / 255.0, blue: 212.0 / 255.0, alpha: 1.0)
    if let gradient = NSGradient(starting: bottomColor, ending: topColor) {
        gradient.draw(in: bodyRect, angle: 90.0)
    }
    NSGraphicsContext.restoreGraphicsState()

    // Subtle top-inner rim highlight
    NSColor(deviceWhite: 1.0, alpha: 0.22).setStroke()
    squircle.lineWidth = max(1.0, size * 0.01)
    squircle.stroke()

    // Crisp white doc.badge.plus SF Symbol centered inside the squircle
    let symbolConfig = NSImage.SymbolConfiguration(pointSize: bodyRect.width * 0.48, weight: .medium)
    if let symbol = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil)?
        .withSymbolConfiguration(symbolConfig) {
        let symSize = symbol.size
        let maxDim = bodyRect.width * 0.62
        let scale = min(maxDim / max(symSize.width, 1), maxDim / max(symSize.height, 1))
        let drawSize = NSSize(width: symSize.width * scale, height: symSize.height * scale)
        let drawRect = NSRect(
            x: bodyRect.midX - drawSize.width / 2.0 + size * 0.012,
            y: bodyRect.midY - drawSize.height / 2.0,
            width: drawSize.width,
            height: drawSize.height
        )

        // Render symbol tinted white into an offscreen rep so edges stay crisp at all resolutions
        let symRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixels,
            pixelsHigh: pixels,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        symRep.size = NSSize(width: size, height: size)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: symRep)
        NSGraphicsContext.current?.imageInterpolation = .high
        symbol.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
        NSColor(deviceWhite: 1.0, alpha: 0.98).setFill()
        NSRect(x: 0, y: 0, width: size, height: size).fill(using: .sourceIn)
        NSGraphicsContext.restoreGraphicsState()

        symRep.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for spec in specs {
    let data = renderIcon(pixels: spec.pixels)
    try data.write(to: outputDir.appendingPathComponent(spec.name))
}
