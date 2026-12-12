#!/usr/bin/env swift
import Cocoa

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_icon.swift <output_iconset_dir>\n", stderr)
    exit(1)
}

let outputDir = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

func renderIcon(pixels: Int) -> Data? {
    let size = CGFloat(pixels)
    guard let rep = NSBitmapImageRep(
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
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = ctx
    ctx.shouldAntialias = true

    let bounds = NSRect(x: 0, y: 0, width: size, height: size)
    let inset = size * 0.08
    let cardRect = bounds.insetBy(dx: inset, dy: inset)
    let cornerRadius = size * 0.22

    // Background rounded square gradient
    let bgPath = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)
    let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.16, green: 0.48, blue: 0.96, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.09, green: 0.29, blue: 0.72, alpha: 1.0)
    )
    gradient?.draw(in: bgPath, angle: -90)

    // Subtle inner highlight border
    NSColor.white.withAlphaComponent(0.22).setStroke()
    bgPath.lineWidth = max(1.0, size * 0.015)
    bgPath.stroke()

    // Back stacked clipboard sheet (represents multiple saved items)
    let backW = size * 0.44
    let backH = size * 0.50
    let backRect = NSRect(x: size * 0.34, y: size * 0.24, width: backW, height: backH)
    let backPath = NSBezierPath(roundedRect: backRect, xRadius: size * 0.06, yRadius: size * 0.06)
    NSColor.white.withAlphaComponent(0.45).setFill()
    backPath.fill()

    // Front clipboard sheet
    let boardW = size * 0.44
    let boardH = size * 0.50
    let boardX = size * 0.22
    let boardY = size * 0.18
    let boardRect = NSRect(x: boardX, y: boardY, width: boardW, height: boardH)
    let boardPath = NSBezierPath(roundedRect: boardRect, xRadius: size * 0.06, yRadius: size * 0.06)
    NSColor.white.withAlphaComponent(0.96).setFill()
    boardPath.fill()

    // Top clip clasp on front clipboard
    let clipW = size * 0.21
    let clipH = size * 0.085
    let clipX = boardX + (boardW - clipW) / 2.0
    let clipY = boardY + boardH - clipH * 0.45
    let clipRect = NSRect(x: clipX, y: clipY, width: clipW, height: clipH)
    let clipPath = NSBezierPath(roundedRect: clipRect, xRadius: size * 0.032, yRadius: size * 0.032)
    NSColor(calibratedRed: 0.82, green: 0.90, blue: 1.0, alpha: 1.0).setFill()
    clipPath.fill()

    // Mini image preview box + text lines inside front sheet
    let accentBlue = NSColor(calibratedRed: 0.14, green: 0.40, blue: 0.86, alpha: 0.88)
    let previewRect = NSRect(
        x: boardX + boardW * 0.16,
        y: boardY + boardH * 0.48,
        width: boardW * 0.68,
        height: boardH * 0.26
    )
    NSColor(calibratedRed: 0.20, green: 0.56, blue: 0.98, alpha: 0.22).setFill()
    NSBezierPath(roundedRect: previewRect, xRadius: size * 0.025, yRadius: size * 0.025).fill()

    accentBlue.setFill()
    let lineH = max(1.5, size * 0.038)
    let lineX = boardX + boardW * 0.16
    let widths: [CGFloat] = [0.68, 0.48]
    let yOffsets: [CGFloat] = [0.31, 0.17]
    for (wRatio, yRatio) in zip(widths, yOffsets) {
        let rect = NSRect(
            x: lineX,
            y: boardY + boardH * yRatio,
            width: boardW * wRatio,
            height: lineH
        )
        NSBezierPath(roundedRect: rect, xRadius: lineH / 2.0, yRadius: lineH / 2.0).fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let sizes: [(String, Int)] = [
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

for (name, px) in sizes {
    guard let data = renderIcon(pixels: px) else {
        fputs("Failed to render \(name)\n", stderr)
        exit(1)
    }
    try data.write(to: outputDir.appendingPathComponent(name))
}
