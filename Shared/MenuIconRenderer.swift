import Cocoa

/// Renders SF Symbols as explicit RGBA bitmaps so Finder Sync XPC TIFF serialization preserves Dark/Light colors.
enum MenuIconRenderer {
    static var isSystemDarkMode: Bool {
        CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        if let style = CFPreferencesCopyAppValue("AppleInterfaceStyle" as CFString, kCFPreferencesAnyApplication) as? String {
            return style.caseInsensitiveCompare("Dark") == .orderedSame
        }
        return false
    }

    static func render(
        symbolName: String,
        pointSize: CGFloat = 12.5,
        canvasSize: NSSize = NSSize(width: 16, height: 16),
        isDarkMode: Bool = isSystemDarkMode
    ) -> NSImage? {
        let color: NSColor = isDarkMode
            ? NSColor(deviceWhite: 1.0, alpha: 0.95)
            : NSColor(deviceWhite: 0.12, alpha: 0.88)

        let sizeConfig = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
        guard let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(sizeConfig)
        else {
            return nil
        }

        let symSize = symbol.size
        let scaleFactor = min(
            1.0,
            min(canvasSize.width / max(symSize.width, 1), canvasSize.height / max(symSize.height, 1))
        )
        let drawSize = NSSize(width: symSize.width * scaleFactor, height: symSize.height * scaleFactor)
        let drawRect = NSRect(
            x: (canvasSize.width - drawSize.width) / 2.0,
            y: (canvasSize.height - drawSize.height) / 2.0,
            width: drawSize.width,
            height: drawSize.height
        )

        let output = NSImage(size: canvasSize)
        for backingScale in [1, 2, 3] {
            let pxW = Int(canvasSize.width) * backingScale
            let pxH = Int(canvasSize.height) * backingScale
            guard let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: pxW,
                pixelsHigh: pxH,
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            ) else {
                continue
            }
            rep.size = canvasSize
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSGraphicsContext.current?.imageInterpolation = .high
            symbol.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
            color.setFill()
            NSRect(origin: .zero, size: canvasSize).fill(using: .sourceIn)
            NSGraphicsContext.restoreGraphicsState()
            output.addRepresentation(rep)
        }
        output.isTemplate = false
        return output
    }
}
