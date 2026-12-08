import AppKit
import CoreGraphics

// Cleanly extracts the glossy 3D orange 'S' mark from its black-background source image
// with anti-aliased alpha feathering and fringe-free un-premultiplication for Light & Dark modes.
guard CommandLine.arguments.count >= 3 else {
    fputs("Usage: swift extract_logo.swift <input.jpg> <output.png>\n", stderr)
    exit(1)
}

let inputPath = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]

guard let nsImg = NSImage(contentsOfFile: inputPath),
      let cgImg = nsImg.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Failed to load input image: \(inputPath)\n", stderr)
    exit(1)
}

let w = cgImg.width
let h = cgImg.height
let bytesPerRow = w * 4
var pixels = [UInt8](repeating: 0, count: h * bytesPerRow)

let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: &pixels,
    width: w,
    height: h,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create CGContext\n", stderr)
    exit(1)
}
ctx.draw(cgImg, in: CGRect(x: 0, y: 0, width: w, height: h))

var alphaMap = [Double](repeating: 0, count: w * h)

for y in 0..<h {
    for x in 0..<w {
        let i = y * bytesPerRow + x * 4
        let r = Double(pixels[i])
        let g = Double(pixels[i + 1])
        let b = Double(pixels[i + 2])
        // Ignore dark/neutral JPEG specks in the black background: real logo pixels are warm/bright
        let maxC = max(r, max(g, b))
        let chroma = maxC - min(r, min(g, b))
        let signal = max(maxC, chroma * 1.15)
        let low = 24.0
        let high = 84.0
        var alpha: Double
        if signal <= low {
            alpha = 0.0
        } else if signal >= high {
            alpha = 1.0
        } else {
            let t = (signal - low) / (high - low)
            alpha = t * t * (3.0 - 2.0 * t)
        }
        // Zero out any neutral dark-gray dust dots outside the main orange body
        if maxC < 90 && (r - b) < 22 {
            alpha = 0.0
        }
        alphaMap[y * w + x] = alpha
    }
}

// Keep ONLY the largest connected component (the 3D 'S'), stripping any stray background specks
var visited = [Bool](repeating: false, count: w * h)
var bestComp: [Int] = []
var stack: [Int] = []
for idx in 0..<(w * h) {
    if alphaMap[idx] > 0.05 && !visited[idx] {
        var comp: [Int] = []
        stack.removeAll(keepingCapacity: true)
        stack.append(idx)
        visited[idx] = true
        while let cur = stack.popLast() {
            comp.append(cur)
            let cx = cur % w
            let cy = cur / w
            if cx > 0 { let n = cur - 1; if !visited[n] && alphaMap[n] > 0.05 { visited[n] = true; stack.append(n) } }
            if cx + 1 < w { let n = cur + 1; if !visited[n] && alphaMap[n] > 0.05 { visited[n] = true; stack.append(n) } }
            if cy > 0 { let n = cur - w; if !visited[n] && alphaMap[n] > 0.05 { visited[n] = true; stack.append(n) } }
            if cy + 1 < h { let n = cur + w; if !visited[n] && alphaMap[n] > 0.05 { visited[n] = true; stack.append(n) } }
        }
        if comp.count > bestComp.count {
            bestComp = comp
        }
    }
}

var keepMask = [Bool](repeating: false, count: w * h)
for idx in bestComp { keepMask[idx] = true }

// Slight 1px edge erosion on the outer dark JPEG rim so Light Mode icon has ZERO black outline!
var cleanAlpha = [Double](repeating: 0, count: w * h)
for y in 1..<(h - 1) {
    for x in 1..<(w - 1) {
        let idx = y * w + x
        guard keepMask[idx] else { continue }
        let a = alphaMap[idx]
        let minNeighbor = min(
            min(alphaMap[idx - 1], alphaMap[idx + 1]),
            min(alphaMap[idx - w], alphaMap[idx + w])
        )
        // Smoothly pull in dark outer halo
        cleanAlpha[idx] = min(a, minNeighbor * 0.72 + a * 0.28)
    }
}

var minX = w, minY = h, maxX = 0, maxY = 0
var outPixels = [UInt8](repeating: 0, count: h * bytesPerRow)

for y in 0..<h {
    for x in 0..<w {
        let idx = y * w + x
        let alpha = cleanAlpha[idx]
        if alpha <= 0.01 { continue }
        if x < minX { minX = x }
        if x > maxX { maxX = x }
        if y < minY { minY = y }
        if y > maxY { maxY = y }

        let i = y * bytesPerRow + x * 4
        var nr = Double(pixels[i])
        var ng = Double(pixels[i + 1])
        var nb = Double(pixels[i + 2])

        // Replace any dark JPEG anti-alias edge tint with pure Scoop orange (#FA681E)
        if alpha < 0.92 {
            let mix = 1.0 - alpha
            nr = nr * alpha + 250.0 * mix
            ng = ng * alpha + 104.0 * mix
            nb = nb * alpha + 26.0 * mix
        }

        outPixels[i]     = UInt8(max(0, min(255, Int(round(nr * alpha)))))
        outPixels[i + 1] = UInt8(max(0, min(255, Int(round(ng * alpha)))))
        outPixels[i + 2] = UInt8(max(0, min(255, Int(round(nb * alpha)))))
        outPixels[i + 3] = UInt8(max(0, min(255, Int(round(alpha * 255.0)))))
    }
}

guard maxX > minX, maxY > minY else {
    fputs("No foreground found in image\n", stderr)
    exit(1)
}

// Add comfortable 4% padding and square-center the cropped S mark at 768x768
let cropW = maxX - minX + 1
let cropH = maxY - minY + 1
let fullCtx = CGContext(
    data: &outPixels,
    width: w,
    height: h,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: cs,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!
let fullImg = fullCtx.makeImage()!
let cropped = fullImg.cropping(to: CGRect(x: minX, y: minY, width: cropW, height: cropH))!

let canvasSize = 768
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: canvasSize,
    pixelsHigh: canvasSize,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let outNS = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = outNS
let octx = outNS.cgContext
octx.interpolationQuality = .high
octx.setAllowsAntialiasing(true)

let pad: CGFloat = 28
let avail = CGFloat(canvasSize) - pad * 2
let scale = min(avail / CGFloat(cropW), avail / CGFloat(cropH))
let dw = CGFloat(cropW) * scale
let dh = CGFloat(cropH) * scale
let dx = (CGFloat(canvasSize) - dw) / 2.0
let dy = (CGFloat(canvasSize) - dh) / 2.0
octx.draw(cropped, in: CGRect(x: dx, y: dy, width: dw, height: dh))
NSGraphicsContext.restoreGraphicsState()

let pngData = rep.representation(using: .png, properties: [:])!
try pngData.write(to: URL(fileURLWithPath: outputPath))
print("Extracted transparent 3D S logo (\(cropW)x\(cropH) -> \(canvasSize)x\(canvasSize)) at \(outputPath)")
