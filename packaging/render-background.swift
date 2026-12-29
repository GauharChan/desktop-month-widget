import AppKit
import Foundation

let width = 1320
let height = 800
let root = URL(fileURLWithPath: CommandLine.arguments.count > 2
    ? CommandLine.arguments[2]
    : FileManager.default.currentDirectoryPath)
let baseURL = root.appendingPathComponent("packaging/dmg-background-pearl.jpg")
let output = URL(fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "packaging/dmg-background.png")

guard let base = NSImage(contentsOf: baseURL) else {
    fputs("failed to load \(baseURL.path)\n", stderr)
    exit(1)
}

guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: width,
    pixelsHigh: height,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("failed to create bitmap\n", stderr)
    exit(1)
}

bitmap.size = NSSize(width: width, height: height)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)

let baseSize = base.size
let scale = max(CGFloat(width) / baseSize.width, CGFloat(height) / baseSize.height)
let drawSize = NSSize(width: baseSize.width * scale, height: baseSize.height * scale)
let drawOrigin = NSPoint(
    x: (CGFloat(width) - drawSize.width) / 2,
    y: (CGFloat(height) - drawSize.height) / 2
)
base.draw(
    in: NSRect(origin: drawOrigin, size: drawSize),
    from: .zero,
    operation: .copy,
    fraction: 1
)

// Finder icon centers sit at the vertical midpoint of the 400pt window.
// Background is @2x, so that midpoint is y = 400 in this bitmap.
let iconCenterY: CGFloat = 400
let arrowStart = NSPoint(x: 500, y: iconCenterY - 18)
let arrowEnd = NSPoint(x: 812, y: iconCenterY + 10)
let control1 = NSPoint(x: 590, y: iconCenterY + 46)
let control2 = NSPoint(x: 710, y: iconCenterY + 46)

let arrowColor = NSColor(calibratedRed: 0.890, green: 0.196, blue: 0.188, alpha: 1)
arrowColor.setStroke()
arrowColor.setFill()

let shaft = NSBezierPath()
shaft.lineWidth = 5
shaft.lineCapStyle = .round
shaft.move(to: arrowStart)
shaft.curve(to: arrowEnd, controlPoint1: control1, controlPoint2: control2)
let dashes: [CGFloat] = [11, 9]
shaft.setLineDash(dashes, count: 2, phase: 0)
shaft.stroke()

let tangent = NSPoint(x: arrowEnd.x - control2.x, y: arrowEnd.y - control2.y)
let tangentLength = max(hypot(tangent.x, tangent.y), 0.001)
let ux = tangent.x / tangentLength
let uy = tangent.y / tangentLength
let px = -uy
let py = ux
let headLength: CGFloat = 22
let headWidth: CGFloat = 12
let tip = NSPoint(x: arrowEnd.x + ux * 8, y: arrowEnd.y + uy * 8)
let left = NSPoint(
    x: tip.x - ux * headLength + px * headWidth,
    y: tip.y - uy * headLength + py * headWidth
)
let right = NSPoint(
    x: tip.x - ux * headLength - px * headWidth,
    y: tip.y - uy * headLength - py * headWidth
)
let head = NSBezierPath()
head.move(to: tip)
head.line(to: left)
head.line(to: right)
head.close()
head.fill()

NSGraphicsContext.restoreGraphicsState()

guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("failed to encode background png\n", stderr)
    exit(1)
}

try png.write(to: output)
