#!/usr/bin/env swift

import AppKit
import CoreGraphics
import Foundation

struct IcnsEntry {
    let type: String
    let pixels: Int
}

// Standard macOS PNG-backed ICNS chunks (16px through 1024px @1x/@2x).
let icnsEntries: [IcnsEntry] = [
    IcnsEntry(type: "icp4", pixels: 16),   // 16x16
    IcnsEntry(type: "icp5", pixels: 32),   // 32x32
    IcnsEntry(type: "ic11", pixels: 32),   // 16x16@2x
    IcnsEntry(type: "icp6", pixels: 64),   // 64x64
    IcnsEntry(type: "ic12", pixels: 64),   // 32x32@2x
    IcnsEntry(type: "ic07", pixels: 128),  // 128x128
    IcnsEntry(type: "ic08", pixels: 256),  // 256x256
    IcnsEntry(type: "ic13", pixels: 256),  // 128x128@2x
    IcnsEntry(type: "ic09", pixels: 512),  // 512x512
    IcnsEntry(type: "ic14", pixels: 512),  // 256x256@2x
    IcnsEntry(type: "ic10", pixels: 1024), // 512x512@2x
]

func renderIconPNG(pixels: Int) -> Data? {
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
    ), let nsContext = NSGraphicsContext(bitmapImageRep: rep) else {
        return nil
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = nsContext
    let ctx = nsContext.cgContext
    let scale = CGFloat(pixels) / 1024.0

    ctx.scaleBy(x: scale, y: scale)
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let colorSpace = CGColorSpaceCreateDeviceRGB()

    // Standard macOS app icon inset (~100pt on 1024pt canvas)
    let tileRect = CGRect(x: 100, y: 100, width: 824, height: 824)
    let cornerRadius: CGFloat = 186
    let tilePath = CGPath(
        roundedRect: tileRect,
        cornerWidth: cornerRadius,
        cornerHeight: cornerRadius,
        transform: nil
    )

    // Subtle drop shadow behind icon tile
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -18),
        blur: 32,
        color: CGColor(colorSpace: colorSpace, components: [0, 0, 0, 0.38])
    )
    ctx.addPath(tilePath)
    ctx.setFillColor(CGColor(colorSpace: colorSpace, components: [0.06, 0.08, 0.13, 1.0])!)
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to rounded tile
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()

    // Background deep twilight gradient
    let bgColors = [
        CGColor(colorSpace: colorSpace, components: [0.11, 0.15, 0.24, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.05, 0.07, 0.11, 1.0])!,
    ] as CFArray
    if let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            bgGradient,
            start: CGPoint(x: 512, y: 924),
            end: CGPoint(x: 512, y: 100),
            options: []
        )
    }

    let center = CGPoint(x: 512, y: 512)

    // Soft cyan spotlight ambient glow (matches Dojo Dim's default accent color)
    let glowColors = [
        CGColor(colorSpace: colorSpace, components: [0.10, 0.72, 1.00, 0.42])!,
        CGColor(colorSpace: colorSpace, components: [0.10, 0.72, 1.00, 0.12])!,
        CGColor(colorSpace: colorSpace, components: [0.10, 0.72, 1.00, 0.00])!,
    ] as CFArray
    if let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 0.48, 1.0]) {
        ctx.drawRadialGradient(
            glowGradient,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: 410,
            options: [.drawsBeforeStartLocation]
        )
    }

    // Subtle outer ripple ring
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.22, 0.78, 1.0, 0.28])!)
    ctx.setLineWidth(14)
    ctx.strokeEllipse(in: CGRect(x: center.x - 305, y: center.y - 305, width: 610, height: 610))

    // Main ring (echoes MenuBarIcon motif)
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.88, 0.95, 1.0, 0.92])!)
    ctx.setLineWidth(40)
    ctx.strokeEllipse(in: CGRect(x: center.x - 224, y: center.y - 224, width: 448, height: 448))

    // Thickened dim crescent arc
    ctx.saveGState()
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.10, 0.72, 1.0, 0.95])!)
    ctx.setLineWidth(68)
    ctx.setLineCap(.round)
    ctx.addArc(
        center: center,
        radius: 174,
        startAngle: 215 * .pi / 180,
        endAngle: 35 * .pi / 180,
        clockwise: true
    )
    ctx.strokePath()
    ctx.restoreGState()

    // Bright center spotlight orb
    let orbColors = [
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 1.0])!,
        CGColor(colorSpace: colorSpace, components: [0.70, 0.92, 1.0, 1.0])!,
    ] as CFArray
    ctx.saveGState()
    let orbRadius: CGFloat = 86
    let orbRect = CGRect(
        x: center.x - orbRadius,
        y: center.y - orbRadius,
        width: orbRadius * 2,
        height: orbRadius * 2
    )
    ctx.addEllipse(in: orbRect)
    ctx.clip()
    if let orbGradient = CGGradient(colorsSpace: colorSpace, colors: orbColors, locations: [0.0, 1.0]) {
        ctx.drawRadialGradient(
            orbGradient,
            startCenter: CGPoint(x: center.x - 20, y: center.y + 24),
            startRadius: 0,
            endCenter: center,
            endRadius: orbRadius,
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }
    ctx.restoreGState()

    // Subtle glass-like top rim highlight
    ctx.addPath(tilePath)
    ctx.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.16])!)
    ctx.setLineWidth(6)
    ctx.strokePath()

    ctx.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    return rep.representation(using: .png, properties: [:])
}

func appendUInt32BigEndian(_ value: UInt32, to data: inout Data) {
    var big = value.bigEndian
    withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
}

func buildICNS(from pngCache: [Int: Data]) -> Data {
    var body = Data()
    for entry in icnsEntries {
        guard let png = pngCache[entry.pixels],
              let typeBytes = entry.type.data(using: .ascii),
              typeBytes.count == 4 else {
            continue
        }
        body.append(typeBytes)
        appendUInt32BigEndian(UInt32(8 + png.count), to: &body)
        body.append(png)
    }

    var file = Data("icns".utf8)
    appendUInt32BigEndian(UInt32(8 + body.count), to: &file)
    file.append(body)
    return file
}

var outputPath: String?
var previewPNGPath: String?
var index = 1
while index < CommandLine.arguments.count {
    let arg = CommandLine.arguments[index]
    if arg == "--preview", index + 1 < CommandLine.arguments.count {
        previewPNGPath = CommandLine.arguments[index + 1]
        index += 2
    } else if outputPath == nil {
        outputPath = arg
        index += 1
    } else {
        fputs("Unexpected argument: \(arg)\n", stderr)
        exit(2)
    }
}

let resolvedOutputPath: String
if let outputPath {
    resolvedOutputPath = outputPath
} else {
    let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
    let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
    resolvedOutputPath = rootURL.appendingPathComponent("Resources/AppIcon.icns").path
}

let outputURL = URL(fileURLWithPath: resolvedOutputPath).standardizedFileURL

do {
    var pngCache: [Int: Data] = [:]
    for pixels in Set(icnsEntries.map(\.pixels)).sorted() {
        guard let pngData = renderIconPNG(pixels: pixels) else {
            fputs("Failed to render \(pixels)px icon\n", stderr)
            exit(1)
        }
        pngCache[pixels] = pngData
    }

    let icnsData = buildICNS(from: pngCache)
    try FileManager.default.createDirectory(
        at: outputURL.deletingLastPathComponent(),
        withIntermediateDirectories: true
    )
    try icnsData.write(to: outputURL, options: .atomic)
    print("Generated \(outputURL.path) (\(icnsData.count) bytes)")

    if let previewPNGPath, let png1024 = pngCache[1024] {
        let previewURL = URL(fileURLWithPath: previewPNGPath).standardizedFileURL
        try png1024.write(to: previewURL, options: .atomic)
        print("Wrote preview \(previewURL.path)")
    }
} catch {
    fputs("Error generating icon: \(error.localizedDescription)\n", stderr)
    exit(1)
}
