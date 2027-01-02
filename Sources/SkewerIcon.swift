import AppKit

/// 選單列上的烤肉串：收起時是實心的肉，展開時只剩外框。
enum SkewerIcon {
    static func image(isOpen: Bool, tilt: CGFloat = 0) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            NSColor.black.set()
            context.translateBy(x: 10, y: 9); context.rotate(by: .pi / 5 + tilt)
            let stick = NSBezierPath(); stick.lineWidth = 1.3; stick.lineCapStyle = .round
            // 竹籤分段畫，展開時才不會穿過空心的肉。
            for (from, to) in [(-10.2, -6.6), (-2.6, -1.9), (1.9, 2.6), (6.6, 10.2)] { stick.move(to: NSPoint(x: from, y: 0)); stick.line(to: NSPoint(x: to, y: 0)) }
            stick.stroke()
            for x in [-4.6, 0, 4.6] {
                let inset = isOpen ? 0.6 : 0
                let piece = NSBezierPath(roundedRect: NSRect(x: x - 1.9, y: -4.2, width: 3.8, height: 8.4).insetBy(dx: inset, dy: inset), xRadius: 1.5, yRadius: 1.5)
                if isOpen { piece.lineWidth = 1.2; piece.stroke() } else { piece.fill() }
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "BarBeQ"
        return image
    }
}
