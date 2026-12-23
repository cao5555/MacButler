import AppKit

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "./AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let specs: [(Int, String)] = [
    (16, "icon_16x16.png"), (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"), (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"), (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"), (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"), (1024, "icon_512x512@2x.png")
]

func render(_ pixels: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(pixels)
    let inset = s * 0.045
    let body = NSBezierPath(roundedRect: NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2),
                            xRadius: s * 0.225, yRadius: s * 0.225)
    let bg = NSGradient(colors: [
        NSColor(calibratedRed: 0.11, green: 0.25, blue: 0.46, alpha: 1),
        NSColor(calibratedRed: 0.035, green: 0.075, blue: 0.15, alpha: 1)
    ])!
    bg.draw(in: body, angle: -70)

    // 顶部高光
    let shine = NSBezierPath(ovalIn: NSRect(x: s * 0.12, y: s * 0.58, width: s * 0.76, height: s * 0.42))
    NSColor(calibratedWhite: 1, alpha: 0.06).setFill()
    shine.fill()

    let center = NSPoint(x: s * 0.5, y: s * 0.47)
    let radius = s * 0.285
    let width = max(1.5, s * 0.072)

    let track = NSBezierPath()
    track.appendArc(withCenter: center, radius: radius, startAngle: -45, endAngle: 225, clockwise: false)
    track.lineWidth = width
    track.lineCapStyle = .round
    NSColor(calibratedWhite: 1, alpha: 0.14).setStroke()
    track.stroke()

    let progress = NSBezierPath()
    progress.appendArc(withCenter: center, radius: radius, startAngle: -45, endAngle: 118, clockwise: false)
    progress.lineWidth = width
    progress.lineCapStyle = .round
    NSColor(calibratedRed: 0.30, green: 0.72, blue: 1.0, alpha: 1).setStroke()
    progress.stroke()

    let knob = NSBezierPath(ovalIn: NSRect(x: center.x + radius * cos(118 * .pi / 180) - width * 0.62,
                                            y: center.y + radius * sin(118 * .pi / 180) - width * 0.62,
                                            width: width * 1.24, height: width * 1.24))
    NSColor(calibratedRed: 0.72, green: 0.90, blue: 1.0, alpha: 1).setFill()
    knob.fill()

    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    let font = NSFont.systemFont(ofSize: s * 0.215, weight: .heavy)
    let attrs: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: NSColor(calibratedWhite: 0.96, alpha: 1),
        .paragraphStyle: paragraph
    ]
    let text = NSAttributedString(string: "M", attributes: attrs)
    let textSize = text.size()
    text.draw(at: NSPoint(x: center.x - textSize.width / 2, y: center.y - textSize.height / 2 + s * 0.005))

    // 底部小圆点装饰（三色状态灯）
    let dots: [(CGFloat, NSColor)] = [
        (-0.10, NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 1)),
        (0.0, NSColor(calibratedRed: 0.30, green: 0.72, blue: 1.0, alpha: 1)),
        (0.10, NSColor(calibratedRed: 0.72, green: 0.55, blue: 0.98, alpha: 1))
    ]
    for (offset, color) in dots {
        let d = s * 0.032
        let dot = NSBezierPath(ovalIn: NSRect(x: center.x + s * offset - d / 2, y: s * 0.165, width: d, height: d))
        color.setFill()
        dot.fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

for (pixels, name) in specs {
    let rep = render(pixels)
    if let data = rep.representation(using: .png, properties: [:]) {
        try data.write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
    }
}
print("iconset written to \(outDir)")
