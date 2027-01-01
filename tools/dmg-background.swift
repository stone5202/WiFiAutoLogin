// 產生安裝映像檔的背景圖（含 2 倍解析度）。用法：dmg-background <輸出.tiff>
import AppKit
func color(_ hex: Int) -> NSColor { NSColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1) }
let size = NSSize(width: 600, height: 400)
let images = [1, 2].map { scale -> NSBitmapImageRep in
    let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 600 * scale, pixelsHigh: 400 * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    image.size = size
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    NSGradient(colors: [color(0xFFFFFF), color(0xDCEEFF)])!.draw(in: NSRect(origin: .zero, size: size), angle: -90)
    // 箭頭：從 App 指向「應用程式」
    let arrow = NSBezierPath(); arrow.lineWidth = 7; arrow.lineCapStyle = .round; arrow.lineJoinStyle = .round
    arrow.move(to: NSPoint(x: 262, y: 225)); arrow.line(to: NSPoint(x: 336, y: 225))
    arrow.move(to: NSPoint(x: 314, y: 247)); arrow.line(to: NSPoint(x: 337, y: 225)); arrow.line(to: NSPoint(x: 314, y: 203))
    color(0x1578D4).setStroke(); arrow.stroke()
    func text(_ string: String, _ y: Double, _ font: NSFont, _ hex: Int) {
        let t = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color(hex)]); t.draw(at: NSPoint(x: (size.width - t.size().width) / 2, y: y))
    }
    text("把「Wi-Fi 自動登入」拉到「應用程式」　·　Drag the app to Applications", 348, .systemFont(ofSize: 15, weight: .semibold), 0x163C63)
    text("第一次打開被擋下時：系統設定 → 隱私權與安全性 → 仍要打開", 48, .systemFont(ofSize: 12), 0x406080)
    text("If macOS blocks it: System Settings → Privacy & Security → Open Anyway", 28, .systemFont(ofSize: 12), 0x406080)
    NSGraphicsContext.current!.flushGraphics()
    return image
}
try! NSBitmapImageRep.tiffRepresentationOfImageReps(in: images)!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
