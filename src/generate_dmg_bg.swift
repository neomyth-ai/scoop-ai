import AppKit
import CoreGraphics

// Generates a 660x420 high-craft DMG installer background matching Scoop.AI's Bento + Liquid Glass language
let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "dmg_bg.png"
let w: CGFloat = 660
let h: CGFloat = 420

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(w),
    pixelsHigh: Int(h),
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
let cs = CGColorSpaceCreateDeviceRGB()

// Crisp warm editorial light canvas
let bgGrad = CGGradient(
    colorsSpace: cs,
    colors: [
        CGColor(red: 0.968, green: 0.968, blue: 0.957, alpha: 1.0),
        CGColor(red: 0.937, green: 0.937, blue: 0.922, alpha: 1.0)
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])

// Soft ambient orange & violet refractive glows
let g1 = CGGradient(
    colorsSpace: cs,
    colors: [CGColor(red: 0.98, green: 0.41, blue: 0.12, alpha: 0.14), CGColor(red: 0.98, green: 0.41, blue: 0.12, alpha: 0)] as CFArray,
    locations: [0, 1]
)!
ctx.drawRadialGradient(g1, startCenter: CGPoint(x: 150, y: 340), startRadius: 0, endCenter: CGPoint(x: 150, y: 340), endRadius: 260, options: [])

let g2 = CGGradient(
    colorsSpace: cs,
    colors: [CGColor(red: 0.55, green: 0.43, blue: 0.97, alpha: 0.14), CGColor(red: 0.55, green: 0.43, blue: 0.97, alpha: 0)] as CFArray,
    locations: [0, 1]
)!
ctx.drawRadialGradient(g2, startCenter: CGPoint(x: 520, y: 90), startRadius: 0, endCenter: CGPoint(x: 520, y: 90), endRadius: 260, options: [])

// Top subtle colored bento accent pips
let pipColors: [(CGFloat, CGColor)] = [
    (28, CGColor(red: 0.98, green: 0.41, blue: 0.12, alpha: 1)),
    (46, CGColor(red: 0.55, green: 0.43, blue: 0.97, alpha: 1)),
    (64, CGColor(red: 0.76, green: 0.96, blue: 0.26, alpha: 1))
]
for (px, col) in pipColors {
    let r = CGRect(x: px, y: h - 42, width: 11, height: 11)
    ctx.setFillColor(col)
    ctx.addPath(CGPath(roundedRect: r, cornerWidth: 3, cornerHeight: 3, transform: nil))
    ctx.fillPath()
}

// Header Title: "Scoop.ai" + "created by NeoMyth"
let titleAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 28, weight: .bold),
    .foregroundColor: NSColor(red: 0.07, green: 0.07, blue: 0.09, alpha: 1)
]
let subAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
    .foregroundColor: NSColor(red: 0.42, green: 0.42, blue: 0.48, alpha: 1)
]
let hintAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 12.5, weight: .semibold),
    .foregroundColor: NSColor(red: 0.30, green: 0.30, blue: 0.35, alpha: 1)
]

let titleStr = NSAttributedString(string: "Scoop.ai", attributes: titleAttrs)
let subStr = NSAttributedString(string: "CREATED BY NEOMYTH  ·  UNIVERSAL MACOS", attributes: subAttrs)
let hintStr = NSAttributedString(string: "Drag Scoop.AI into Applications to install", attributes: hintAttrs)

titleStr.draw(at: CGPoint(x: (w - titleStr.size().width) / 2, y: h - 68))
subStr.draw(at: CGPoint(x: (w - subStr.size().width) / 2, y: h - 90))
hintStr.draw(at: CGPoint(x: (w - hintStr.size().width) / 2, y: 34))

// Center Liquid Glass Circular Arrow Pill pointing from App (x=185) -> Applications (x=475)
let arrowCenter = CGPoint(x: w / 2, y: 210)
let pillRect = CGRect(x: arrowCenter.x - 30, y: arrowCenter.y - 30, width: 60, height: 60)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 14, color: CGColor(red: 0.98, green: 0.41, blue: 0.12, alpha: 0.32))
ctx.setFillColor(CGColor(red: 0.98, green: 0.41, blue: 0.12, alpha: 1))
ctx.fillEllipse(in: pillRect)
ctx.restoreGState()

ctx.saveGState()
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
ctx.setLineWidth(4.5)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.move(to: CGPoint(x: arrowCenter.x - 13, y: arrowCenter.y))
ctx.addLine(to: CGPoint(x: arrowCenter.x + 13, y: arrowCenter.y))
ctx.move(to: CGPoint(x: arrowCenter.x + 3, y: arrowCenter.y + 10))
ctx.addLine(to: CGPoint(x: arrowCenter.x + 13, y: arrowCenter.y))
ctx.addLine(to: CGPoint(x: arrowCenter.x + 3, y: arrowCenter.y - 10))
ctx.strokePath()
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()

let data = rep.representation(using: .png, properties: [:])!
try data.write(to: URL(fileURLWithPath: outPath))
print("Generated DMG background at \(outPath)")
