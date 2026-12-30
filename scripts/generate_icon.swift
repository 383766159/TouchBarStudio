#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

// Generates an Apple HIG-compliant 1024x1024 macOS app icon for TouchBar Studio
// Usage: swift scripts/generate_icon.swift [output.png]

let outPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "Assets/AppIcon-1024.png"

let canvasSize: CGFloat = 1024
let colorSpace = CGColorSpace(name: CGColorSpace.displayP3) ?? CGColorSpaceCreateDeviceRGB()

guard let ctx = CGContext(
    data: nil,
    width: Int(canvasSize),
    height: Int(canvasSize),
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create CGContext\n", stderr)
    exit(1)
}

ctx.setAllowsAntialiasing(true)
ctx.setShouldAntialias(true)
ctx.interpolationQuality = .high

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [r, g, b, a])!
}

/// Smooth continuous Apple-style squircle path (superellipse-like Bezier approximation)
func makeSquirclePath(in rect: CGRect, radius: CGFloat) -> CGPath {
    // NSBezierPath continuous rounded rect matches macOS HIG curvature cleanly
    let nsPath = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    let cgPath = CGMutablePath()
    var pts = [NSPoint](repeating: .zero, count: 3)
    for i in 0..<nsPath.elementCount {
        switch nsPath.element(at: i, associatedPoints: &pts) {
        case .moveTo: cgPath.move(to: pts[0])
        case .lineTo: cgPath.addLine(to: pts[0])
        case .curveTo, .cubicCurveTo: cgPath.addCurve(to: pts[2], control1: pts[0], control2: pts[1])
        case .quadraticCurveTo: cgPath.addQuadCurve(to: pts[1], control: pts[0])
        case .closePath: cgPath.closeSubpath()
        @unknown default: break
        }
    }
    return cgPath
}

// 1. Apple HIG standard macOS icon grid: 824x824 centered inside 1024x1024
let inset: CGFloat = 100
let tileRect = CGRect(x: inset, y: inset, width: canvasSize - inset * 2, height: canvasSize - inset * 2)
let tileRadius: CGFloat = 186 // ~22.5% of 824pt matches macOS Sequoia/Sonoma squircle
let tilePath = makeSquirclePath(in: tileRect, radius: tileRadius)

// Outer ambient drop shadow (standard macOS icon elevation)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: rgba(0, 0, 0, 0.42))
ctx.addPath(tilePath)
ctx.setFillColor(rgba(0.08, 0.085, 0.105, 1.0))
ctx.fillPath()
ctx.restoreGState()

// Clip everything inside the squircle tile
ctx.saveGState()
ctx.addPath(tilePath)
ctx.clip()

// 2. Deep anodized obsidian / space-black chassis gradient
let bgGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        rgba(0.165, 0.175, 0.215, 1.0), // Top graphite sheen
        rgba(0.095, 0.102, 0.128, 1.0), // Mid obsidian
        rgba(0.052, 0.056, 0.072, 1.0), // Bottom deep anodized black
    ] as CFArray,
    locations: [0.0, 0.48, 1.0]
)!
ctx.drawLinearGradient(
    bgGrad,
    start: CGPoint(x: canvasSize / 2, y: tileRect.maxY),
    end: CGPoint(x: canvasSize / 2, y: tileRect.minY),
    options: []
)

// Subtle cool radial studio overhead light at top-center
let topLight = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        rgba(0.42, 0.56, 0.95, 0.18),
        rgba(0.42, 0.56, 0.95, 0.0),
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawRadialGradient(
    topLight,
    startCenter: CGPoint(x: canvasSize * 0.5, y: tileRect.maxY - 60),
    startRadius: 0,
    endCenter: CGPoint(x: canvasSize * 0.5, y: tileRect.maxY - 60),
    endRadius: 540,
    options: [.drawsBeforeStartLocation]
)

// Soft ambient OLED glow spilled onto the chassis around the center Touch Bar
let oledAmbient = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        rgba(0.20, 0.85, 0.65, 0.18),
        rgba(0.28, 0.56, 1.00, 0.10),
        rgba(0.28, 0.56, 1.00, 0.0),
    ] as CFArray,
    locations: [0.0, 0.45, 1.0]
)!
ctx.drawRadialGradient(
    oledAmbient,
    startCenter: CGPoint(x: canvasSize * 0.5, y: canvasSize * 0.52),
    startRadius: 0,
    endCenter: CGPoint(x: canvasSize * 0.5, y: canvasSize * 0.52),
    endRadius: 380,
    options: [.drawsBeforeStartLocation]
)

// 3. Subtle MacBook keyboard deck silhouette cues (minimal machined rows above & below)
func drawKeyRow(y: CGFloat, count: Int, keyH: CGFloat, alpha: CGFloat) {
    let totalW: CGFloat = 668
    let startX = (canvasSize - totalW) / 2
    let gap: CGFloat = 14
    let keyW = (totalW - gap * CGFloat(count - 1)) / CGFloat(count)
    for i in 0..<count {
        let kr = CGRect(x: startX + CGFloat(i) * (keyW + gap), y: y, width: keyW, height: keyH)
        let kp = CGPath(roundedRect: kr, cornerWidth: 14, cornerHeight: 14, transform: nil)
        ctx.addPath(kp)
        ctx.setFillColor(rgba(1, 1, 1, alpha * 0.045))
        ctx.fillPath()
        ctx.addPath(kp)
        ctx.setStrokeColor(rgba(1, 1, 1, alpha * 0.07))
        ctx.setLineWidth(1.5)
        ctx.strokePath()
    }
}

// Hint of lower MacBook keyboard deck rows for instant hardware recognition
drawKeyRow(y: 244, count: 6, keyH: 76, alpha: 0.95)
drawKeyRow(y: 146, count: 5, keyH: 76, alpha: 0.45)

// Subtle precision studio ruler ticks above the Touch Bar strip
let tickY: CGFloat = 716
for i in 0...16 {
    let tx = 184 + CGFloat(i) * 41
    let isMajor = i % 4 == 0
    let th: CGFloat = isMajor ? 18 : 10
    ctx.setFillColor(rgba(1, 1, 1, isMajor ? 0.26 : 0.11))
    ctx.fill(CGRect(x: tx - 1.5, y: tickY, width: 3, height: th))
}

// 4. Recessed Precision CNC OLED Touch Bar Bezel (Hero Element)
let barRect = CGRect(x: 152, y: 416, width: 720, height: 236)
let barPath = CGPath(roundedRect: barRect, cornerWidth: 54, cornerHeight: 54, transform: nil)

// Recessed outer rim bevel highlight
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: rgba(0, 0, 0, 0.72))
ctx.addPath(barPath)
ctx.setFillColor(rgba(0.02, 0.022, 0.028, 1.0))
ctx.fillPath()
ctx.restoreGState()

// Bezel metallic border
ctx.addPath(barPath)
ctx.setStrokeColor(rgba(1, 1, 1, 0.18))
ctx.setLineWidth(3.0)
ctx.strokePath()

// Inner OLED pure black glass cavity
let oledRect = barRect.insetBy(dx: 16, dy: 16)
let oledPath = CGPath(roundedRect: oledRect, cornerWidth: 38, cornerHeight: 38, transform: nil)
ctx.addPath(oledPath)
ctx.setFillColor(rgba(0.0, 0.0, 0.0, 1.0))
ctx.fillPath()

// 5. Three Crisp Glowing Bento Widgets Inside the OLED Strip
let innerY = oledRect.minY + 20
let innerH = oledRect.height - 40 // 152pt tall widgets

// Widget A (Left): Quick Action / Control Pill (Violet-Blue glow)
let leftPill = CGRect(x: oledRect.minX + 18, y: innerY, width: 146, height: innerH)
let leftPath = CGPath(roundedRect: leftPill, cornerWidth: 28, cornerHeight: 28, transform: nil)
ctx.addPath(leftPath)
ctx.setFillColor(rgba(0.11, 0.118, 0.155, 1.0))
ctx.fillPath()
ctx.addPath(leftPath)
ctx.setStrokeColor(rgba(0.55, 0.50, 1.0, 0.42))
ctx.setLineWidth(2.5)
ctx.strokePath()

// Inside Left Pill: 2x2 crisp luminous control grid (representing Quick Actions)
let gridSize: CGFloat = 34
let gridGap: CGFloat = 14
let gridOriginX = leftPill.midX - gridSize - gridGap / 2
let gridOriginY = leftPill.midY - gridSize - gridGap / 2
let gridColors: [CGColor] = [
    rgba(0.36, 0.66, 1.0, 0.95),
    rgba(0.72, 0.54, 1.0, 0.95),
    rgba(1.0, 0.36, 0.52, 0.95),
    rgba(0.32, 0.85, 0.98, 0.95),
]
for idx in 0..<4 {
    let col = CGFloat(idx % 2)
    let row = CGFloat(1 - idx / 2)
    let r = CGRect(
        x: gridOriginX + col * (gridSize + gridGap),
        y: gridOriginY + row * (gridSize + gridGap),
        width: gridSize,
        height: gridSize
    )
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 10, color: gridColors[idx])
    let p = CGPath(roundedRect: r, cornerWidth: 9, cornerHeight: 9, transform: nil)
    ctx.addPath(p)
    ctx.setFillColor(gridColors[idx])
    ctx.fillPath()
    ctx.restoreGState()
}

// Widget B (Center): Hero Telemetry Sparkline Capsule (Emerald / Cyan OLED waveform)
let midPill = CGRect(x: leftPill.maxX + 18, y: innerY, width: 298, height: innerH)
let midPath = CGPath(roundedRect: midPill, cornerWidth: 28, cornerHeight: 28, transform: nil)
ctx.addPath(midPath)
ctx.setFillColor(rgba(0.095, 0.115, 0.135, 1.0))
ctx.fillPath()
ctx.addPath(midPath)
ctx.setStrokeColor(rgba(0.24, 0.92, 0.64, 0.45))
ctx.setLineWidth(2.5)
ctx.strokePath()

// Clip sparkline inside Center Capsule
ctx.saveGState()
ctx.addPath(midPath)
ctx.clip()

// Subtle gridlines inside telemetry widget
for j in 1...3 {
    let gy = midPill.minY + CGFloat(j) * (midPill.height / 4)
    ctx.setStrokeColor(rgba(1, 1, 1, 0.055))
    ctx.setLineWidth(1.5)
    ctx.move(to: CGPoint(x: midPill.minX + 16, y: gy))
    ctx.addLine(to: CGPoint(x: midPill.maxX - 16, y: gy))
    ctx.strokePath()
}

let samples: [CGFloat] = [0.22, 0.30, 0.26, 0.48, 0.42, 0.68, 0.56, 0.84, 0.66, 0.78, 0.52, 0.72, 0.64]
let padX: CGFloat = 20
let waveW = midPill.width - padX * 2
let waveBottom = midPill.minY + 26
let waveH = midPill.height - 54
let stepX = waveW / CGFloat(samples.count - 1)

let strokeWave = CGMutablePath()
let fillWave = CGMutablePath()
for (i, s) in samples.enumerated() {
    let x = midPill.minX + padX + CGFloat(i) * stepX
    let y = waveBottom + s * waveH
    if i == 0 {
        strokeWave.move(to: CGPoint(x: x, y: y))
        fillWave.move(to: CGPoint(x: midPill.minX, y: midPill.minY))
        fillWave.addLine(to: CGPoint(x: midPill.minX, y: y))
        fillWave.addLine(to: CGPoint(x: x, y: y))
    } else {
        let prevX = midPill.minX + padX + CGFloat(i - 1) * stepX
        let prevY = waveBottom + samples[i - 1] * waveH
        let midX = (prevX + x) / 2
        strokeWave.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: midX, y: prevY), control2: CGPoint(x: midX, y: y))
        fillWave.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: midX, y: prevY), control2: CGPoint(x: midX, y: y))
    }
}
fillWave.addLine(to: CGPoint(x: midPill.maxX, y: waveBottom + samples.last! * waveH))
fillWave.addLine(to: CGPoint(x: midPill.maxX, y: midPill.minY))
fillWave.closeSubpath()

// Gradient under waveform
ctx.saveGState()
ctx.addPath(fillWave)
ctx.clip()
let waveFillGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        rgba(0.22, 0.92, 0.64, 0.36),
        rgba(0.20, 0.80, 0.96, 0.0),
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawLinearGradient(
    waveFillGrad,
    start: CGPoint(x: midPill.midX, y: midPill.maxY - 14),
    end: CGPoint(x: midPill.midX, y: midPill.minY + 4),
    options: []
)
ctx.restoreGState()

// Glowing waveform stroke
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 16, color: rgba(0.22, 0.95, 0.66, 0.88))
ctx.addPath(strokeWave)
ctx.setStrokeColor(rgba(0.32, 0.96, 0.72, 1.0))
ctx.setLineWidth(9.0)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.strokePath()
ctx.restoreGState()

// Luminous live endpoint dot
let lastX = midPill.maxX - padX
let lastY = waveBottom + samples.last! * waveH
ctx.saveGState()
ctx.setShadow(offset: .zero, blur: 14, color: rgba(0.4, 1.0, 0.8, 1.0))
ctx.setFillColor(rgba(1, 1, 1, 1))
ctx.fillEllipse(in: CGRect(x: lastX - 8, y: lastY - 8, width: 16, height: 16))
ctx.restoreGState()

ctx.restoreGState() // end midPill clip

// Widget C (Right): Hardware Slider + Status Capsule (Warm Amber & Cyan)
let rightPill = CGRect(x: midPill.maxX + 18, y: innerY, width: oledRect.maxX - (midPill.maxX + 18) - 18, height: innerH)
let rightPath = CGPath(roundedRect: rightPill, cornerWidth: 28, cornerHeight: 28, transform: nil)
ctx.addPath(rightPath)
ctx.setFillColor(rgba(0.11, 0.115, 0.14, 1.0))
ctx.fillPath()
ctx.addPath(rightPath)
ctx.setStrokeColor(rgba(1.0, 0.76, 0.25, 0.42))
ctx.setLineWidth(2.5)
ctx.strokePath()

// Two stacked tactile slider tracks inside Right Pill
func drawMiniSlider(y: CGFloat, progress: CGFloat, color: CGColor) {
    let trackW = rightPill.width - 44
    let trackH: CGFloat = 18
    let tx = rightPill.minX + 22
    let trackRect = CGRect(x: tx, y: y, width: trackW, height: trackH)
    let tp = CGPath(roundedRect: trackRect, cornerWidth: 9, cornerHeight: 9, transform: nil)
    ctx.addPath(tp)
    ctx.setFillColor(rgba(1, 1, 1, 0.13))
    ctx.fillPath()

    let fillW = max(trackH, trackW * progress)
    let fillRect = CGRect(x: tx, y: y, width: fillW, height: trackH)
    let fp = CGPath(roundedRect: fillRect, cornerWidth: 9, cornerHeight: 9, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: 10, color: color)
    ctx.addPath(fp)
    ctx.setFillColor(color)
    ctx.fillPath()
    ctx.restoreGState()

    // White tactile thumb
    let thumbR: CGFloat = 15
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: rgba(0, 0, 0, 0.5))
    ctx.setFillColor(rgba(1, 1, 1, 1))
    ctx.fillEllipse(in: CGRect(x: tx + fillW - thumbR, y: y + trackH / 2 - thumbR, width: thumbR * 2, height: thumbR * 2))
    ctx.restoreGState()
}

drawMiniSlider(y: rightPill.midY + 18, progress: 0.72, color: rgba(1.0, 0.76, 0.24, 1.0))
drawMiniSlider(y: rightPill.midY - 36, progress: 0.48, color: rgba(0.28, 0.82, 1.0, 1.0))

// 6. Subtle OLED Glass Diagonal Reflection across the Touch Bar
ctx.saveGState()
ctx.addPath(oledPath)
ctx.clip()
let glassGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        rgba(1, 1, 1, 0.11),
        rgba(1, 1, 1, 0.02),
        rgba(1, 1, 1, 0.0),
    ] as CFArray,
    locations: [0.0, 0.45, 1.0]
)!
ctx.drawLinearGradient(
    glassGrad,
    start: CGPoint(x: oledRect.minX, y: oledRect.maxY),
    end: CGPoint(x: oledRect.minX + 180, y: oledRect.minY + 40),
    options: []
)
ctx.restoreGState()

// 7. Outer Squircle Glass Rim Specular Highlight (gives authentic macOS hardware polish)
ctx.addPath(tilePath)
ctx.setStrokeColor(rgba(1, 1, 1, 0.18))
ctx.setLineWidth(4.0)
ctx.strokePath()

ctx.restoreGState() // end tilePath clip

guard let cgImage = ctx.makeImage() else {
    fputs("Failed to make CGImage\n", stderr)
    exit(1)
}

let outURL = URL(fileURLWithPath: outPath)
try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
let rep = NSBitmapImageRep(cgImage: cgImage)
rep.size = NSSize(width: canvasSize, height: canvasSize)
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}
try pngData.write(to: outURL)
print("Generated icon: \(outURL.path)")
