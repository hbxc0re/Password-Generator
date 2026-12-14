import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: generate_icon.swift <output-icns-path>\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(
    at: outputURL.deletingLastPathComponent(),
    withIntermediateDirectories: true
)

func renderIcon(pixelSize: Int) -> CGImage {
    let size = NSSize(width: pixelSize, height: pixelSize)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = size

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high

    let rect = NSRect(x: 0, y: 0, width: pixelSize, height: pixelSize)
    let inset = CGFloat(pixelSize) * 0.08
    let iconRect = rect.insetBy(dx: inset, dy: inset)
    let cornerRadius = iconRect.width * 0.22

    let bgPath = NSBezierPath(roundedRect: iconRect, xRadius: cornerRadius, yRadius: cornerRadius)
    let gradient = NSGradient(
        colors: [
            NSColor(calibratedRed: 0.11, green: 0.20, blue: 0.38, alpha: 1.0),
            NSColor(calibratedRed: 0.07, green: 0.11, blue: 0.22, alpha: 1.0)
        ]
    )!
    gradient.draw(in: bgPath, angle: -65)

    NSColor.white.withAlphaComponent(0.18).setStroke()
    bgPath.lineWidth = max(1.0, CGFloat(pixelSize) * 0.015)
    bgPath.stroke()

    if let symbol = NSImage(systemSymbolName: "key.fill", accessibilityDescription: nil) {
        let config = NSImage.SymbolConfiguration(pointSize: CGFloat(pixelSize) * 0.44, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [
                NSColor(calibratedRed: 0.34, green: 0.88, blue: 0.72, alpha: 1.0)
            ]))
        let configured = symbol.withSymbolConfiguration(config) ?? symbol
        let symSize = configured.size
        let drawRect = NSRect(
            x: (CGFloat(pixelSize) - symSize.width) / 2.0,
            y: (CGFloat(pixelSize) - symSize.height) / 2.0,
            width: symSize.width,
            height: symSize.height
        )
        configured.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.cgImage!
}

let sizes = [16, 32, 64, 128, 256, 512, 1024]
guard let destination = CGImageDestinationCreateWithURL(
    outputURL as CFURL,
    UTType.icns.identifier as CFString,
    sizes.count,
    nil
) else {
    fputs("Failed to create ICNS destination at \(outputURL.path)\n", stderr)
    exit(1)
}

for px in sizes {
    CGImageDestinationAddImage(destination, renderIcon(pixelSize: px), nil)
}

if !CGImageDestinationFinalize(destination) {
    fputs("Failed to finalize ICNS at \(outputURL.path)\n", stderr)
    exit(1)
}
