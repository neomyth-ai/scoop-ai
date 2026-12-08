import AppKit
import CoreGraphics

// Generates crisp 1024x1024 Dark Mode & Light Mode macOS App Icons using the 3D glossy Scoop.ai 'S' logo
// Usage: swift generate_icon.swift <logo_s.png> <out.png> [dark|light]
let args = CommandLine.arguments
let logoPath = args.count > 1 ? args[1] : "assets/logo_s.png"
let outPath  = args.count > 2 ? args[2] : "AppIcon1024.png"
let mode     = args.count > 3 ? args[3].lowercased() : "dark"
let isLight  = (mode == "light")

let size: CGFloat = 1024

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size),
    pixelsHigh: Int(size),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = nsCtx
let ctx = nsCtx.cgContext
ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high
let cs = CGColorSpaceCreateDeviceRGB()

// 1. Standard macOS Sequoia/Tahoe Squircle geometry (824x824 centered in 1024x1024 canvas)
let pad: CGFloat = 92
let iconRect = CGRect(x: pad, y: pad, width: size - pad * 2, height: size - pad * 2)
let cornerRadius: CGFloat = 192
let squircle = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

// Outer macOS icon drop shadow
ctx.saveGState()
ctx.setShadow(
    offset: CGSize(width: 0, height: -18),
    blur: 34,
    color: CGColor(red: 0, green: 0, blue: 0, alpha: isLight ? 0.22 : 0.42)
)
ctx.addPath(squircle)
ctx.setFillColor(isLight
    ? CGColor(red: 0.98, green: 0.978, blue: 0.97, alpha: 1.0)
    : CGColor(red: 0.043, green: 0.043, blue: 0.070, alpha: 1.0))
ctx.fillPath()
ctx.restoreGState()

// Clip interior to squircle
ctx.saveGState()
ctx.addPath(squircle)
ctx.clip()

if isLight {
    // LIGHT MODE ICON: Pure porcelain-white frosted glass with warm sunlit tangerine subtle corner glow
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
            CGColor(red: 0.955, green: 0.950, blue: 0.942, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(bgGrad, start: CGPoint(x: size * 0.2, y: size), end: CGPoint(x: size * 0.85, y: 0), options: [])

    let warmBloom = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1.0, green: 0.45, blue: 0.12, alpha: 0.16),
            CGColor(red: 1.0, green: 0.45, blue: 0.12, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(
        warmBloom,
        startCenter: CGPoint(x: 512, y: 492),
        startRadius: 0,
        endCenter: CGPoint(x: 512, y: 492),
        endRadius: 390,
        options: []
    )
} else {
    // DARK MODE ICON (Matches Naresh's Brand Identity Sheet): Deep Obsidian #0B0B12 + Luminous Warm Orange Core Glow
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 0.12, green: 0.08, blue: 0.06, alpha: 1.0),
            CGColor(red: 0.043, green: 0.043, blue: 0.070, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(bgGrad, start: CGPoint(x: size * 0.25, y: size), end: CGPoint(x: size * 0.75, y: 0), options: [])

    // Warm radiant tangerine backlight behind the 3D S
    let coreGlow = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1.0, green: 0.42, blue: 0.10, alpha: 0.62),
            CGColor(red: 0.95, green: 0.32, blue: 0.06, alpha: 0.22),
            CGColor(red: 0.043, green: 0.043, blue: 0.070, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 0.50, 1.0]
    )!
    ctx.drawRadialGradient(
        coreGlow,
        startCenter: CGPoint(x: 512, y: 505),
        startRadius: 0,
        endCenter: CGPoint(x: 512, y: 505),
        endRadius: 420,
        options: []
    )

    // Subtle top-right amber rim aura
    let rimGlow = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1.0, green: 0.54, blue: 0.24, alpha: 0.28),
            CGColor(red: 1.0, green: 0.54, blue: 0.24, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(
        rimGlow,
        startCenter: CGPoint(x: 780, y: 780),
        startRadius: 0,
        endCenter: CGPoint(x: 780, y: 780),
        endRadius: 320,
        options: []
    )
}

// 2. Draw the extracted 3D glossy tangerine 'S' logo centered inside the squircle
if let logoNS = NSImage(contentsOfFile: logoPath),
   let logoCG = logoNS.cgImage(forProposedRect: nil, context: nil, hints: nil) {
    let logoSize: CGFloat = 610
    let logoRect = CGRect(
        x: (size - logoSize) / 2.0,
        y: (size - logoSize) / 2.0 - 4,
        width: logoSize,
        height: logoSize
    )
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -18),
        blur: isLight ? 28 : 34,
        color: isLight
            ? CGColor(red: 0.85, green: 0.34, blue: 0.06, alpha: 0.32)
            : CGColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 0.55)
    )
    ctx.draw(logoCG, in: logoRect)
    ctx.restoreGState()
}

// 3. Liquid Glass top specular highlight sheen
let topGlass = CGGradient(
    colorsSpace: cs,
    colors: [
        CGColor(red: 1, green: 1, blue: 1, alpha: isLight ? 0.55 : 0.16),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawLinearGradient(topGlass, start: CGPoint(x: 512, y: iconRect.maxY), end: CGPoint(x: 512, y: iconRect.maxY - 260), options: [])

ctx.restoreGState()

// Crisp inner glass rim border
ctx.saveGState()
ctx.addPath(squircle)
ctx.setStrokeColor(isLight
    ? CGColor(red: 0.12, green: 0.12, blue: 0.15, alpha: 0.10)
    : CGColor(red: 1.0, green: 0.65, blue: 0.42, alpha: 0.32))
ctx.setLineWidth(5)
ctx.strokePath()
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()

let data = rep.representation(using: .png, properties: [:])!
try data.write(to: URL(fileURLWithPath: outPath))
print("Generated \(mode) icon at \(outPath)")
