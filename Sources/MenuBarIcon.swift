import AppKit

/// 選單列圖示：和 App 圖示一樣的盾牌，鏤空的 Wi‑Fi 弧線＋狀態符號。
/// 做成 template 圖，系統會自動配合深淺色選單列；和系統的 Wi‑Fi 圖示一眼就能分開。
enum MenuBarIcon {
    enum Glyph { case check, exclamation, dots, pause, cross }

    static func glyph(for status: CaptiveStatus) -> Glyph {
        switch status {
        case .online: return .check
        case .captive, .attention: return .exclamation
        case .loggingIn, .reconnecting, .starting: return .dots
        case .paused: return .pause
        case .wifiOff, .notConnected, .offline: return .cross
        }
    }

    private static var cache: [String: NSImage] = [:]

    static func image(for status: CaptiveStatus) -> NSImage {
        let g = glyph(for: status)
        let key = "\(g)"
        if let img = cache[key] { return img }
        let img = draw(g)
        cache[key] = img
        return img
    }

    /// 和 App 圖示同一個造型：實心盾牌，上半部鏤空兩道 Wi‑Fi 弧線，下半部鏤空狀態符號。
    static func draw(_ glyph: Glyph, size: NSSize = NSSize(width: 16, height: 16)) -> NSImage {
        let img = NSImage(size: size, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let s = rect.height / 16         // 以 16pt 為基準
            ctx.scaleBy(x: s, y: s)
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.setStrokeColor(NSColor.black.cgColor)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            // 盾牌：上緣微微拱起，兩側往下收成尖底
            let shield = CGMutablePath()
            shield.move(to: CGPoint(x: 1.3, y: 13.0))
            shield.addQuadCurve(to: CGPoint(x: 14.7, y: 13.0), control: CGPoint(x: 8, y: 16.6))
            shield.addLine(to: CGPoint(x: 14.7, y: 8.2))
            shield.addCurve(to: CGPoint(x: 8, y: 0.3), control1: CGPoint(x: 14.7, y: 4.2), control2: CGPoint(x: 11.2, y: 1.6))
            shield.addCurve(to: CGPoint(x: 1.3, y: 8.2), control1: CGPoint(x: 4.8, y: 1.6), control2: CGPoint(x: 1.3, y: 4.2))
            shield.closeSubpath()
            ctx.addPath(shield)
            ctx.fillPath()

            ctx.setBlendMode(.clear)
            // Wi‑Fi 兩道弧
            let c = CGPoint(x: 8, y: 8.3)
            let half = CGFloat.pi * 0.27
            ctx.setLineWidth(1.35)
            for r in [4.4, 2.2] as [CGFloat] {
                ctx.addArc(center: c, radius: r, startAngle: .pi / 2 - half, endAngle: .pi / 2 + half, clockwise: false)
                ctx.strokePath()
            }
            // 狀態符號（盾牌下半部）
            let b = CGPoint(x: 8, y: 4.9)
            ctx.setLineWidth(1.5)
            switch glyph {
            case .check:
                ctx.move(to: CGPoint(x: b.x - 2.5, y: b.y + 0.2))
                ctx.addLine(to: CGPoint(x: b.x - 0.7, y: b.y - 1.6))
                ctx.addLine(to: CGPoint(x: b.x + 2.6, y: b.y + 1.7))
                ctx.strokePath()
            case .exclamation:
                ctx.move(to: CGPoint(x: b.x, y: b.y + 1.9))
                ctx.addLine(to: CGPoint(x: b.x, y: b.y - 0.3))
                ctx.strokePath()
                ctx.fillEllipse(in: CGRect(x: b.x - 0.85, y: b.y - 2.6, width: 1.7, height: 1.7))
            case .dots:
                for dx in [-2.4, 0, 2.4] as [CGFloat] {
                    ctx.fillEllipse(in: CGRect(x: b.x + dx - 0.85, y: b.y - 0.85, width: 1.7, height: 1.7))
                }
            case .pause:
                ctx.fill(CGRect(x: b.x - 1.8, y: b.y - 1.9, width: 1.3, height: 3.8))
                ctx.fill(CGRect(x: b.x + 0.5, y: b.y - 1.9, width: 1.3, height: 3.8))
            case .cross:
                ctx.move(to: CGPoint(x: b.x - 1.7, y: b.y - 1.7)); ctx.addLine(to: CGPoint(x: b.x + 1.7, y: b.y + 1.7))
                ctx.move(to: CGPoint(x: b.x - 1.7, y: b.y + 1.7)); ctx.addLine(to: CGPoint(x: b.x + 1.7, y: b.y - 1.7))
                ctx.strokePath()
            }
            ctx.setBlendMode(.normal)
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = "Wi‑Fi 自動登入"
        return img
    }

    /// 開發用：把所有狀態放大畫在淺色與深色底上，存成 PNG 檢查。
    static func preview(to path: String) {
        let glyphs: [Glyph] = [.check, .exclamation, .dots, .pause, .cross]
        let scale: CGFloat = 8
        let cell = NSSize(width: 16 * scale + 40, height: 16 * scale + 40)
        let size = NSSize(width: cell.width * CGFloat(glyphs.count), height: cell.height * 2 + 60)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        for (row, dark) in [false, true].enumerated() {
            let y = CGFloat(1 - row) * cell.height + 60
            (dark ? NSColor(white: 0.15, alpha: 1) : NSColor(white: 0.93, alpha: 1)).setFill()
            NSRect(x: 0, y: y, width: size.width, height: cell.height).fill()
            for (i, g) in glyphs.enumerated() {
                let big = draw(g, size: NSSize(width: 16 * scale, height: 16 * scale))
                let tinted = NSImage(size: big.size, flipped: false) { r in
                    big.draw(in: r)
                    (dark ? NSColor.white : NSColor.black).set()
                    r.fill(using: .sourceAtop)
                    return true
                }
                tinted.draw(in: NSRect(x: CGFloat(i) * cell.width + 20, y: y + 20, width: big.size.width, height: big.size.height))
            }
        }
        // 實際大小（1x、2x）
        NSColor(white: 0.93, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: size.width, height: 60).fill()
        for (i, g) in glyphs.enumerated() {
            draw(g).draw(in: NSRect(x: CGFloat(i) * 60 + 20, y: 22, width: 16, height: 16))
            draw(g, size: NSSize(width: 32, height: 32)).draw(in: NSRect(x: 360 + CGFloat(i) * 70, y: 14, width: 32, height: 32))
        }
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
