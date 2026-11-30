import SwiftUI

/// 會隨今天工作進度流沙的金色沙漏。
struct HourglassView: View {
    var progress: Double
    var flowing: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !flowing)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                draw(in: &g, size: size, t: t)
            }
        }
    }

    private func draw(in g: inout GraphicsContext, size: CGSize, t: Double) {
        let w = size.width, h = size.height
        let capH: CGFloat = 8
        let top = capH + 2, bottom = h - capH - 2
        let mid = h / 2
        let neck: CGFloat = 4
        let bulbW = w * 0.78
        let cx = w / 2
        let p = min(max(progress, 0), 1)

        var topBulb = Path()
        topBulb.move(to: CGPoint(x: cx - bulbW / 2, y: top))
        topBulb.addLine(to: CGPoint(x: cx + bulbW / 2, y: top))
        topBulb.addCurve(to: CGPoint(x: cx + neck, y: mid),
                         control1: CGPoint(x: cx + bulbW / 2, y: top + (mid - top) * 0.55),
                         control2: CGPoint(x: cx + neck, y: mid - (mid - top) * 0.25))
        topBulb.addLine(to: CGPoint(x: cx - neck, y: mid))
        topBulb.addCurve(to: CGPoint(x: cx - bulbW / 2, y: top),
                         control1: CGPoint(x: cx - neck, y: mid - (mid - top) * 0.25),
                         control2: CGPoint(x: cx - bulbW / 2, y: top + (mid - top) * 0.55))
        topBulb.closeSubpath()

        var bottomBulb = Path()
        bottomBulb.move(to: CGPoint(x: cx - neck, y: mid))
        bottomBulb.addLine(to: CGPoint(x: cx + neck, y: mid))
        bottomBulb.addCurve(to: CGPoint(x: cx + bulbW / 2, y: bottom),
                            control1: CGPoint(x: cx + neck, y: mid + (bottom - mid) * 0.25),
                            control2: CGPoint(x: cx + bulbW / 2, y: bottom - (bottom - mid) * 0.55))
        bottomBulb.addLine(to: CGPoint(x: cx - bulbW / 2, y: bottom))
        bottomBulb.addCurve(to: CGPoint(x: cx - neck, y: mid),
                            control1: CGPoint(x: cx - bulbW / 2, y: bottom - (bottom - mid) * 0.55),
                            control2: CGPoint(x: cx - neck, y: mid + (bottom - mid) * 0.25))
        bottomBulb.closeSubpath()

        let sand = Gradient(colors: [Color(red: 1, green: 0.9, blue: 0.55), Color(red: 0.98, green: 0.65, blue: 0.2)])
        let usable = (mid - top) * 0.92

        // 玻璃底色
        g.fill(topBulb, with: .color(.white.opacity(0.06)))
        g.fill(bottomBulb, with: .color(.white.opacity(0.06)))

        // 上半部的沙（剩下的時間）
        let topSandH = usable * (1 - p)
        if topSandH > 0.5 {
            var c = g
            c.clip(to: topBulb)
            c.fill(Path(CGRect(x: 0, y: mid - topSandH, width: w, height: topSandH)),
                   with: .linearGradient(sand, startPoint: CGPoint(x: 0, y: mid - topSandH), endPoint: CGPoint(x: 0, y: mid)))
        }

        // 下半部的沙（已賺到的），頂端是小沙丘
        let botSandH = (bottom - mid) * 0.92 * p
        if botSandH > 0.5 {
            var c = g
            c.clip(to: bottomBulb)
            var mound = Path()
            let y0 = bottom - botSandH
            mound.move(to: CGPoint(x: 0, y: bottom))
            mound.addLine(to: CGPoint(x: 0, y: y0 + 10))
            mound.addQuadCurve(to: CGPoint(x: w, y: y0 + 10), control: CGPoint(x: cx, y: y0 - 10))
            mound.addLine(to: CGPoint(x: w, y: bottom))
            mound.closeSubpath()
            c.fill(mound, with: .linearGradient(sand, startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: bottom)))
        }

        // 流下來的沙
        if flowing && p < 1 {
            let streamEnd = bottom - botSandH + 2
            var stream = Path()
            stream.move(to: CGPoint(x: cx, y: mid - 2))
            stream.addLine(to: CGPoint(x: cx, y: streamEnd))
            g.stroke(stream, with: .color(Color(red: 1, green: 0.85, blue: 0.45)),
                     style: StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [3, 4], dashPhase: -t * 40))
            // 小火花
            for i in 0..<4 {
                let a = (t * 2.2 + Double(i) * 0.25).truncatingRemainder(dividingBy: 1)
                let x = cx + CGFloat(sin(Double(i) * 2.1 + t * 3)) * 6 * a
                let y = streamEnd - CGFloat(a) * 6
                g.fill(Path(ellipseIn: CGRect(x: x - 1, y: y - 1, width: 2, height: 2)),
                       with: .color(.white.opacity(0.8 * (1 - a))))
            }
        }

        // 玻璃外框與高光
        g.stroke(topBulb, with: .color(.white.opacity(0.55)), lineWidth: 1.4)
        g.stroke(bottomBulb, with: .color(.white.opacity(0.55)), lineWidth: 1.4)
        var shine = Path()
        shine.move(to: CGPoint(x: cx - bulbW / 2 + 8, y: top + 8))
        shine.addQuadCurve(to: CGPoint(x: cx - neck - 6, y: mid - 14), control: CGPoint(x: cx - bulbW / 2 + 10, y: mid - 30))
        g.stroke(shine, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 2, lineCap: .round))

        // 上下木框（金色）
        let capW = w * 0.92
        for y in [CGFloat(0), h - capH] {
            let r = CGRect(x: cx - capW / 2, y: y, width: capW, height: capH)
            g.fill(Path(roundedRect: r, cornerRadius: 3),
                   with: .linearGradient(Gradient(colors: [Color(red: 1, green: 0.85, blue: 0.5), Color(red: 0.75, green: 0.45, blue: 0.15)]),
                                         startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: y + capH)))
        }
    }
}

/// 上班中從天而降、會轉的金幣。
struct CoinRain: View {
    var active: Bool
    private let count = 16

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !active)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                guard active else { return }
                for i in 0..<count {
                    let seed = Double(i) * 12.9898
                    let rand = { (k: Double) in (sin(seed * k) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude }
                    let speed = 0.06 + rand(1.3) * 0.08
                    let phase = rand(2.7)
                    let a = (t * speed + phase).truncatingRemainder(dividingBy: 1)
                    let x = CGFloat(rand(3.1)) * size.width + CGFloat(sin(t * 0.8 + seed)) * 8
                    let y = CGFloat(a) * (size.height + 40) - 20
                    let d = CGFloat(7 + rand(4.3) * 7)
                    let spin = abs(cos(t * (1.5 + rand(5.9) * 2) + seed))
                    let rect = CGRect(x: x - d * spin / 2, y: y - d / 2, width: max(1.5, d * spin), height: d)
                    let fade = min(1, a * 5) * min(1, (1 - a) * 3)
                    g.opacity = 0.55 * fade
                    g.fill(Path(ellipseIn: rect),
                           with: .linearGradient(Gradient(colors: [Color(red: 1, green: 0.93, blue: 0.6), Color(red: 0.95, green: 0.6, blue: 0.15)]),
                                                 startPoint: CGPoint(x: rect.minX, y: rect.minY), endPoint: CGPoint(x: rect.maxX, y: rect.maxY)))
                    g.stroke(Path(ellipseIn: rect.insetBy(dx: rect.width * 0.2, dy: d * 0.2)), with: .color(.white.opacity(0.5)), lineWidth: 0.6)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
