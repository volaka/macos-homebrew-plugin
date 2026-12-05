// Generates packaging/AppIcon.icns from Core Graphics shapes.
// Usage: swift scripts/make-icon.swift packaging/AppIcon.icns
// Set ICON_KEEP_PNG_DIR to also keep the iconset PNGs for inspection.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvas: CGFloat = 1024

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) -> CGColor {
    CGColor(srgbRed: red / 255, green: green / 255, blue: blue / 255, alpha: 1)
}

func roundedPath(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func drawBackground(in ctx: CGContext) {
    let background = roundedPath(CGRect(x: 40, y: 40, width: 944, height: 944), 210)
    ctx.saveGState()
    ctx.addPath(background)
    ctx.clip()
    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [color(122, 78, 48), color(78, 46, 26)] as CFArray,
        locations: [0, 1]
    )
    if let gradient {
        ctx.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: 984),
            end: CGPoint(x: 0, y: 40),
            options: []
        )
    }
    ctx.restoreGState()
}

func drawMug(in ctx: CGContext) {
    let amber = color(255, 176, 46)
    // Handle: a thick stroked ring on the right of the mug.
    ctx.setStrokeColor(amber)
    ctx.setLineWidth(80)
    ctx.addEllipse(in: CGRect(x: 600, y: 330, width: 230, height: 270))
    ctx.strokePath()

    // Body: rounded at the bottom, flat on top.
    ctx.setFillColor(amber)
    ctx.addPath(roundedPath(CGRect(x: 214, y: 250, width: 500, height: 440), 90))
    ctx.fillPath()
    ctx.fill(CGRect(x: 214, y: 560, width: 500, height: 130))

    // Steam: three bold strokes rising above the mug.
    ctx.setLineCap(.round)
    ctx.setLineWidth(52)
    for index in 0..<3 {
        let posX = 320 + CGFloat(index) * 140
        ctx.move(to: CGPoint(x: posX, y: 770))
        ctx.addCurve(
            to: CGPoint(x: posX, y: 880),
            control1: CGPoint(x: posX + 45, y: 800),
            control2: CGPoint(x: posX - 45, y: 850)
        )
        ctx.strokePath()
    }
}

func renderPNG(pixels: Int, to url: URL) throws {
    guard let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        throw CocoaError(.fileWriteUnknown)
    }
    ctx.interpolationQuality = .high
    ctx.scaleBy(x: CGFloat(pixels) / canvas, y: CGFloat(pixels) / canvas)
    drawBackground(in: ctx)
    drawMug(in: ctx)
    guard let image = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else {
        throw CocoaError(.fileWriteUnknown)
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
}

func run() throws {
    guard CommandLine.arguments.count == 2 else {
        FileHandle.standardError.write(Data("usage: make-icon.swift <output.icns>\n".utf8))
        exit(2)
    }
    let output = URL(fileURLWithPath: CommandLine.arguments[1])
    let work = FileManager.default.temporaryDirectory
        .appendingPathComponent("brewnotifier-icon-\(ProcessInfo.processInfo.processIdentifier)")
    let iconset = work.appendingPathComponent("AppIcon.iconset")
    try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: work) }

    for base in [16, 32, 128, 256, 512] {
        try renderPNG(pixels: base, to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
        try renderPNG(pixels: base * 2, to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
    }
    if let keep = ProcessInfo.processInfo.environment["ICON_KEEP_PNG_DIR"] {
        let keepURL = URL(fileURLWithPath: keep)
        try? FileManager.default.removeItem(at: keepURL)
        try FileManager.default.copyItem(at: iconset, to: keepURL)
    }

    let tool = Process()
    tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
    tool.arguments = ["-c", "icns", iconset.path, "-o", output.path]
    try tool.run()
    tool.waitUntilExit()
    guard tool.terminationStatus == 0 else { exit(tool.terminationStatus) }
}

do {
    try run()
} catch {
    FileHandle.standardError.write(Data("make-icon failed: \(error)\n".utf8))
    exit(1)
}
