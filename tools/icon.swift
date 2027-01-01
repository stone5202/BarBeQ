// 產生 App 圖示：swiftc 編譯後執行，輸出 1024px PNG。圖案是炭火上的一支烤肉串。
import AppKit
let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
let context = NSGraphicsContext.current!.cgContext
func color(_ hex: Int, _ a: Double = 1) -> NSColor { NSColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: a) }
func rounded(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> NSBezierPath { NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r) }
func shadow(_ blur: Double, _ dy: Double, _ a: Double, _ c: NSColor = .black) { let s = NSShadow(); s.shadowBlurRadius = blur; s.shadowOffset = NSSize(width: 0, height: -dy); s.shadowColor = c.withAlphaComponent(a); s.set() }
func isolated(_ body: () -> Void) { NSGraphicsContext.saveGraphicsState(); body(); NSGraphicsContext.restoreGraphicsState() }

// 底板：暖橘色，下方像炭火一樣更亮
let plate = rounded(100, 100, 824, 824, 186)
isolated { shadow(24, 10, 0.3); color(0xE8562A).setFill(); plate.fill() }
NSGradient(colors: [color(0xFF9A3D), color(0xF26A2E), color(0xC93A22)])!.draw(in: plate, angle: -90)
isolated {
    plate.addClip()
    NSGradient(colors: [color(0xFFD36B, 0.75), color(0xFFD36B, 0)])!.draw(fromCenter: NSPoint(x: 512, y: 90), radius: 0, toCenter: NSPoint(x: 512, y: 90), radius: 560, options: [])
}

// 以下都在斜放的座標裡畫：x 沿著竹籤，原點在圖示中央
context.translateBy(x: 512, y: 512); context.rotate(by: .pi / 4)

// 竹籤：左下是握把，右上是尖端
let stick = NSBezierPath()
stick.move(to: NSPoint(x: -452, y: -13)); stick.line(to: NSPoint(x: 400, y: -13)); stick.line(to: NSPoint(x: 452, y: 0))
stick.line(to: NSPoint(x: 400, y: 13)); stick.line(to: NSPoint(x: -452, y: 13))
stick.appendArc(withCenter: NSPoint(x: -452, y: 0), radius: 13, startAngle: 90, endAngle: 270); stick.close()
isolated { shadow(16, 10, 0.3); color(0xF3D9A4).setFill(); stick.fill() }
NSGradient(colors: [color(0xFFF0CC), color(0xDDB26E)])!.draw(in: stick, angle: -90)

func piece(_ path: NSBezierPath, _ top: Int, _ bottom: Int, marks: [Double] = []) {
    isolated { shadow(26, 14, 0.34); color(bottom).setFill(); path.fill() }
    NSGradient(colors: [color(top), color(bottom)])!.draw(in: path, angle: -90)
    isolated {
        path.addClip()
        // 烤痕
        color(0x3A1408, 0.55).setStroke()
        for x in marks { let m = NSBezierPath(); m.lineWidth = 17; m.lineCapStyle = .round; m.move(to: NSPoint(x: x - 26, y: -84)); m.line(to: NSPoint(x: x + 26, y: 84)); m.stroke() }
        // 醬汁的亮邊
        let b = path.bounds
        color(0xFFFFFF, 0.30).setFill(); rounded(b.minX + 26, b.maxY - 36, b.width - 52, 15, 7.5).fill()
    }
}
// 肉、青椒、肉、洋蔥、肉
piece(rounded(-306, -124, 156, 248, 58), 0xB9582B, 0x77290F, marks: [-256, -200])
piece(rounded(-138, -106, 74, 212, 34), 0x9BD354, 0x4C9A2E)
piece(rounded(-52, -124, 156, 248, 58), 0xB9582B, 0x77290F, marks: [-2, 54])
piece(rounded(116, -106, 62, 212, 30), 0xFFF3DC, 0xEBC48F)
piece(rounded(190, -124, 156, 248, 58), 0xB9582B, 0x77290F, marks: [240, 296])
try! image.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
