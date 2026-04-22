#!/usr/bin/env swift
// Generates Resources/AppIcon.icns for IsMarketOpen.
import AppKit

let S: CGFloat = 1024

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(S), pixelsHigh: Int(S),
    bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = nsCtx
let cg = nsCtx.cgContext

// ── Background ──────────────────────────────────────────────────────────────
let bgColor = CGColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1.0)
cg.setFillColor(bgColor)
let bgPath = CGPath(
    roundedRect: CGRect(x: 0, y: 0, width: S, height: S),
    cornerWidth: S * 0.22, cornerHeight: S * 0.22, transform: nil
)
cg.addPath(bgPath); cg.fillPath()

// ── Bar chart (4 bars, CG origin = bottom-left) ──────────────────────────────
let green = CGColor(red: 0.12, green: 0.86, blue: 0.47, alpha: 1.0)
let dim   = CGColor(red: 0.30, green: 0.34, blue: 0.45, alpha: 1.0)

let barW: CGFloat    = S * 0.115
let spacing: CGFloat = S * 0.060
let totalW           = 4 * barW + 3 * spacing
let startX           = (S - totalW) / 2
let baseY: CGFloat   = S * 0.20
let maxH: CGFloat    = S * 0.60

// heights as fraction of maxH; last bar is tallest and green
let fractions: [CGFloat] = [0.38, 0.52, 0.44, 0.76]
let colors: [CGColor]    = [dim, dim, dim, green]

for i in 0..<4 {
    let x = startX + CGFloat(i) * (barW + spacing)
    let h = maxH * fractions[i]

    // thin wick extending above bar top
    let wickH: CGFloat = S * 0.06
    cg.setFillColor(colors[i])
    let wickRect = CGRect(x: x + barW * 0.42, y: baseY + h, width: barW * 0.16, height: wickH)
    cg.fill(wickRect)

    // body
    cg.setFillColor(colors[i])
    let barRect = CGRect(x: x, y: baseY, width: barW, height: h)
    let barPath = CGPath(
        roundedRect: barRect,
        cornerWidth: barW * 0.28, cornerHeight: barW * 0.28, transform: nil
    )
    cg.addPath(barPath); cg.fillPath()
}

// ── Trend line connecting wick tops ─────────────────────────────────────────
cg.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.55))
cg.setLineWidth(S * 0.022)
cg.setLineCap(.round)
cg.setLineJoin(.round)
for i in 0..<4 {
    let x = startX + CGFloat(i) * (barW + spacing) + barW / 2
    let y = baseY + maxH * fractions[i] + S * 0.06
    i == 0 ? cg.move(to: CGPoint(x: x, y: y)) : cg.addLine(to: CGPoint(x: x, y: y))
}
cg.strokePath()

// ── Save 1024×1024 PNG ───────────────────────────────────────────────────────
let pngData = rep.representation(using: .png, properties: [:])!
let tmpURL = URL(fileURLWithPath: "/tmp/AppIcon_1024.png")
try! pngData.write(to: tmpURL)
print("Wrote \(tmpURL.path)")
