import AppKit
import CoreGraphics
import Foundation

func renderIconData(size: Int) -> Data {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        fatalError("Failed to create CGContext")
    }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    // macOS icon safe inset (standard ~9.8% margin so it matches Apple Dock icon scale)
    let inset = s * 0.098
    let iconRect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cornerRadius = iconRect.width * 0.225

    // Outer subtle drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.018), blur: s * 0.04, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.35))
    let bgPath = CGPath(roundedRect: iconRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.addPath(bgPath)
    ctx.setFillColor(CGColor(red: 0.07, green: 0.11, blue: 0.22, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to rounded squircle
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    // Split day/night diagonal gradient background (deep LA midnight indigo -> bright Shanghai sky teal-blue)
    let bgColors = [
        CGColor(red: 0.06, green: 0.09, blue: 0.20, alpha: 1.0),
        CGColor(red: 0.10, green: 0.22, blue: 0.45, alpha: 1.0),
        CGColor(red: 0.14, green: 0.45, blue: 0.72, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.52, 1.0]) {
        ctx.drawLinearGradient(
            grad,
            start: CGPoint(x: iconRect.minX, y: iconRect.maxY),
            end: CGPoint(x: iconRect.maxX, y: iconRect.minY),
            options: []
        )
    }

    // Subtle warm sun glow in top-right (Shanghai daytime)
    let sunGlowColors = [
        CGColor(red: 1.0, green: 0.72, blue: 0.28, alpha: 0.38),
        CGColor(red: 1.0, green: 0.72, blue: 0.28, alpha: 0.0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: colorSpace, colors: sunGlowColors, locations: [0.0, 1.0]) {
        let glowCenter = CGPoint(x: iconRect.maxX - iconRect.width * 0.22, y: iconRect.maxY - iconRect.height * 0.22)
        ctx.drawRadialGradient(glow, startCenter: glowCenter, startRadius: 0, endCenter: glowCenter, endRadius: iconRect.width * 0.55, options: [])
    }

    // Subtle cool moon glow in bottom-left (LA night)
    let moonGlowColors = [
        CGColor(red: 0.45, green: 0.55, blue: 1.0, alpha: 0.28),
        CGColor(red: 0.45, green: 0.55, blue: 1.0, alpha: 0.0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: colorSpace, colors: moonGlowColors, locations: [0.0, 1.0]) {
        let glowCenter = CGPoint(x: iconRect.minX + iconRect.width * 0.22, y: iconRect.minY + iconRect.height * 0.22)
        ctx.drawRadialGradient(glow, startCenter: glowCenter, startRadius: 0, endCenter: glowCenter, endRadius: iconRect.width * 0.50, options: [])
    }

    // Helper to draw a sleek minimalist clock dial
    func drawClockDial(center: CGPoint, radius: CGFloat, isLight: Bool, hourAngleDeg: CGFloat, minuteAngleDeg: CGFloat) {
        ctx.saveGState()

        // Dial drop shadow
        ctx.setShadow(offset: CGSize(width: 0, height: -radius * 0.08), blur: radius * 0.22, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.32))
        let dialRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        ctx.setFillColor(isLight
            ? CGColor(red: 0.97, green: 0.98, blue: 1.0, alpha: 0.96)
            : CGColor(red: 0.11, green: 0.14, blue: 0.24, alpha: 0.94))
        ctx.fillEllipse(in: dialRect)
        ctx.restoreGState()

        // Crisp ring border
        ctx.setStrokeColor(isLight
            ? CGColor(red: 1, green: 1, blue: 1, alpha: 0.9)
            : CGColor(red: 0.55, green: 0.72, blue: 1.0, alpha: 0.42))
        ctx.setLineWidth(radius * 0.065)
        ctx.strokeEllipse(in: dialRect.insetBy(dx: radius * 0.03, dy: radius * 0.03))

        // 12 subtle hour ticks
        for i in 0..<12 {
            let angle = CGFloat(i) * (.pi / 6.0)
            let isMajor = (i % 3 == 0)
            let innerR = radius * (isMajor ? 0.70 : 0.78)
            let outerR = radius * 0.87
            let p1 = CGPoint(x: center.x + cos(angle) * innerR, y: center.y + sin(angle) * innerR)
            let p2 = CGPoint(x: center.x + cos(angle) * outerR, y: center.y + sin(angle) * outerR)
            ctx.setStrokeColor(isLight
                ? CGColor(red: 0.15, green: 0.22, blue: 0.36, alpha: isMajor ? 0.75 : 0.32)
                : CGColor(red: 0.85, green: 0.92, blue: 1.0, alpha: isMajor ? 0.82 : 0.35))
            ctx.setLineWidth(radius * (isMajor ? 0.06 : 0.032))
            ctx.setLineCap(.round)
            ctx.move(to: p1)
            ctx.addLine(to: p2)
            ctx.strokePath()
        }

        // Hour hand
        let hRad = (90.0 - hourAngleDeg) * .pi / 180.0
        ctx.setStrokeColor(isLight
            ? CGColor(red: 0.10, green: 0.15, blue: 0.28, alpha: 1.0)
            : CGColor(red: 0.95, green: 0.97, blue: 1.0, alpha: 1.0))
        ctx.setLineWidth(radius * 0.105)
        ctx.setLineCap(.round)
        ctx.move(to: center)
        ctx.addLine(to: CGPoint(x: center.x + cos(hRad) * radius * 0.46, y: center.y + sin(hRad) * radius * 0.46))
        ctx.strokePath()

        // Minute hand
        let mRad = (90.0 - minuteAngleDeg) * .pi / 180.0
        ctx.setStrokeColor(isLight
            ? CGColor(red: 0.16, green: 0.45, blue: 0.88, alpha: 1.0)
            : CGColor(red: 0.98, green: 0.62, blue: 0.22, alpha: 1.0))
        ctx.setLineWidth(radius * 0.078)
        ctx.setLineCap(.round)
        ctx.move(to: center)
        ctx.addLine(to: CGPoint(x: center.x + cos(mRad) * radius * 0.65, y: center.y + sin(mRad) * radius * 0.65))
        ctx.strokePath()

        // Center pin
        let pinR = radius * 0.085
        ctx.setFillColor(isLight
            ? CGColor(red: 0.96, green: 0.48, blue: 0.18, alpha: 1.0)
            : CGColor(red: 0.35, green: 0.72, blue: 1.0, alpha: 1.0))
        ctx.fillEllipse(in: CGRect(x: center.x - pinR, y: center.y - pinR, width: pinR * 2, height: pinR * 2))
    }

    // Back-left dark dial (e.g., Los Angeles 1:20 AM)
    let backCenter = CGPoint(x: iconRect.minX + iconRect.width * 0.38, y: iconRect.minY + iconRect.height * 0.60)
    drawClockDial(center: backCenter, radius: iconRect.width * 0.285, isLight: false, hourAngleDeg: 40, minuteAngleDeg: 120)

    // Front-right light dial (e.g., Shanghai 5:20 PM)
    let frontCenter = CGPoint(x: iconRect.minX + iconRect.width * 0.63, y: iconRect.minY + iconRect.height * 0.40)
    drawClockDial(center: frontCenter, radius: iconRect.width * 0.295, isLight: true, hourAngleDeg: 160, minuteAngleDeg: 120)

    // Subtle glass top highlight
    let highlightColors = [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.22),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
    ] as CFArray
    if let hGrad = CGGradient(colorsSpace: colorSpace, colors: highlightColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            hGrad,
            start: CGPoint(x: iconRect.midX, y: iconRect.maxY),
            end: CGPoint(x: iconRect.midX, y: iconRect.maxY - iconRect.height * 0.35),
            options: []
        )
    }

    // Inner hairline border
    ctx.addPath(bgPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
    ctx.setLineWidth(s * 0.006)
    ctx.strokePath()

    ctx.restoreGState()

    guard let cgImage = ctx.makeImage() else {
        fatalError("Failed to create CGImage")
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        fatalError("Failed to encode PNG")
    }
    return pngData
}

func makeICNS(outputPath: String, previewPath: String?) {
    // Standard macOS PNG-in-ICNSOSType entries
    let entries: [(String, Int)] = [
        ("icp4", 16),
        ("icp5", 32),
        ("ic11", 32),
        ("icp6", 64),
        ("ic12", 64),
        ("ic07", 128),
        ("ic13", 256),
        ("ic08", 256),
        ("ic14", 512),
        ("ic09", 512),
        ("ic10", 1024)
    ]

    var cache: [Int: Data] = [:]
    var body = Data()

    for (code, size) in entries {
        let png: Data
        if let existing = cache[size] {
            png = existing
        } else {
            let rendered = renderIconData(size: size)
            cache[size] = rendered
            png = rendered
        }
        body.append(contentsOf: code.utf8)
        var chunkLen = UInt32(png.count + 8).bigEndian
        body.append(Data(bytes: &chunkLen, count: 4))
        body.append(png)
    }

    var icns = Data()
    icns.append(contentsOf: "icns".utf8)
    var totalLen = UInt32(body.count + 8).bigEndian
    icns.append(Data(bytes: &totalLen, count: 4))
    icns.append(body)

    try! icns.write(to: URL(fileURLWithPath: outputPath))
    if let previewPath, let png1024 = cache[1024] {
        try! png1024.write(to: URL(fileURLWithPath: previewPath))
    }
}

let args = CommandLine.arguments
guard args.count >= 2 else {
    print("Usage: generate_icon <output.icns> [preview.png]")
    exit(1)
}
let preview = args.count >= 3 ? args[2] : nil
makeICNS(outputPath: args[1], previewPath: preview)
print("Generated \(args[1])")
