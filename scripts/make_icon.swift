// 產生 App 圖示 PNG：swift scripts/make_icon.swift <輸出.png> <像素>
import AppKit

let args = CommandLine.arguments
let out = args[1]
let px = CGFloat(Int(args[2]) ?? 1024)

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(px), pixelsHigh: Int(px), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let s = px / 1024

// 底板：macOS 圓角方形 + 紫色極光漸層
let inset = 100 * s
let rect = NSRect(x: inset, y: inset, width: px - 2 * inset, height: px - 2 * inset)
let bg = NSBezierPath(roundedRect: rect, xRadius: 185 * s, yRadius: 185 * s)
NSGradient(colors: [NSColor(red: 0.42, green: 0.13, blue: 0.48, alpha: 1),
                    NSColor(red: 0.12, green: 0.07, blue: 0.32, alpha: 1),
                    NSColor(red: 0.04, green: 0.20, blue: 0.33, alpha: 1)])!.draw(in: bg, angle: -60)
NSColor.white.withAlphaComponent(0.18).setStroke()
bg.lineWidth = 4 * s
bg.stroke()

let gold = NSGradient(colors: [NSColor(red: 1, green: 0.94, blue: 0.62, alpha: 1),
                               NSColor(red: 1, green: 0.74, blue: 0.27, alpha: 1),
                               NSColor(red: 0.9, green: 0.5, blue: 0.14, alpha: 1)])!
let cx = px / 2, top = 760 * s, bottom = 264 * s, mid = (top + bottom) / 2
let bw = 330 * s, neck = 16 * s

func bulb(_ yEdge: CGFloat) -> NSBezierPath {
    let p = NSBezierPath()
    let dir: CGFloat = yEdge > mid ? 1 : -1
    p.move(to: NSPoint(x: cx - bw / 2, y: yEdge))
    p.line(to: NSPoint(x: cx + bw / 2, y: yEdge))
    p.curve(to: NSPoint(x: cx + neck, y: mid),
            controlPoint1: NSPoint(x: cx + bw / 2, y: yEdge - dir * (abs(yEdge - mid)) * 0.55),
            controlPoint2: NSPoint(x: cx + neck, y: mid + dir * abs(yEdge - mid) * 0.25))
    p.line(to: NSPoint(x: cx - neck, y: mid))
    p.curve(to: NSPoint(x: cx - bw / 2, y: yEdge),
            controlPoint1: NSPoint(x: cx - neck, y: mid + dir * abs(yEdge - mid) * 0.25),
            controlPoint2: NSPoint(x: cx - bw / 2, y: yEdge - dir * abs(yEdge - mid) * 0.55))
    p.close()
    return p
}

let topB = bulb(top), botB = bulb(bottom)
NSColor.white.withAlphaComponent(0.1).setFill()
topB.fill(); botB.fill()

// 上方剩一點沙、下方堆滿金沙
NSGraphicsContext.saveGraphicsState()
topB.addClip()
gold.draw(in: NSRect(x: 0, y: mid, width: px, height: 90 * s), angle: -90)
NSGraphicsContext.restoreGraphicsState()

NSGraphicsContext.saveGraphicsState()
botB.addClip()
let mound = NSBezierPath()
mound.move(to: NSPoint(x: 0, y: bottom))
mound.line(to: NSPoint(x: 0, y: bottom + 120 * s))
mound.curve(to: NSPoint(x: px, y: bottom + 120 * s), controlPoint1: NSPoint(x: cx - 80 * s, y: bottom + 230 * s), controlPoint2: NSPoint(x: cx + 80 * s, y: bottom + 230 * s))
mound.line(to: NSPoint(x: px, y: bottom))
mound.close()
gold.draw(in: mound, angle: -90)
NSGraphicsContext.restoreGraphicsState()

// 沙流
let stream = NSBezierPath()
stream.move(to: NSPoint(x: cx, y: mid))
stream.line(to: NSPoint(x: cx, y: bottom + 175 * s))
stream.lineWidth = 9 * s
NSColor(red: 1, green: 0.85, blue: 0.45, alpha: 1).setStroke()
stream.stroke()

NSColor.white.withAlphaComponent(0.75).setStroke()
for b in [topB, botB] { b.lineWidth = 10 * s; b.stroke() }

// 金色上下框
for y in [top, bottom - 44 * s] {
    let cap = NSBezierPath(roundedRect: NSRect(x: cx - 220 * s, y: y, width: 440 * s, height: 44 * s), xRadius: 16 * s, yRadius: 16 * s)
    gold.draw(in: cap, angle: -90)
}

// 金幣
let coin = NSBezierPath(ovalIn: NSRect(x: 640 * s, y: 610 * s, width: 170 * s, height: 170 * s))
gold.draw(in: coin, angle: -45)
NSColor.white.withAlphaComponent(0.6).setStroke()
coin.lineWidth = 6 * s
coin.stroke()
let sign = NSAttributedString(string: "$", attributes: [
    .font: NSFont.systemFont(ofSize: 120 * s, weight: .heavy),
    .foregroundColor: NSColor(red: 0.55, green: 0.3, blue: 0.05, alpha: 1)])
let sz = sign.size()
sign.draw(at: NSPoint(x: 725 * s - sz.width / 2, y: 695 * s - sz.height / 2))

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
