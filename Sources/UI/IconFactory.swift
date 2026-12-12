import Cocoa

enum IconFactory {
    /// Menu bar template icon compatible with macOS 10.15+
    static func menuBarIcon() -> NSImage {
        if #available(macOS 11.0, *),
           let symbol = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard for macOS") {
            symbol.isTemplate = true
            return symbol
        }

        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setStroke()

            // Outer clipboard body
            let boardRect = NSRect(x: 3.5, y: 2.0, width: 11.0, height: 12.5)
            let boardPath = NSBezierPath(roundedRect: boardRect, xRadius: 2.0, yRadius: 2.0)
            boardPath.lineWidth = 1.4
            boardPath.stroke()

            // Top clip clasp
            let clipRect = NSRect(x: 6.5, y: 13.0, width: 5.0, height: 2.5)
            let clipPath = NSBezierPath(roundedRect: clipRect, xRadius: 1.0, yRadius: 1.0)
            clipPath.lineWidth = 1.3
            clipPath.stroke()

            // Lines inside clipboard
            let line1 = NSBezierPath()
            line1.move(to: NSPoint(x: 6.0, y: 9.5))
            line1.line(to: NSPoint(x: 12.0, y: 9.5))
            line1.lineWidth = 1.2
            line1.stroke()

            let line2 = NSBezierPath()
            line2.move(to: NSPoint(x: 6.0, y: 6.5))
            line2.line(to: NSPoint(x: 10.5, y: 6.5))
            line2.lineWidth = 1.2
            line2.stroke()

            return true
        }
        image.isTemplate = true
        return image
    }

    static func symbolImage(name: String, fallbackText: String, pointSize: CGFloat = 12) -> NSImage? {
        if #available(macOS 11.0, *),
           let img = NSImage(systemSymbolName: name, accessibilityDescription: fallbackText) {
            img.isTemplate = true
            return img
        }
        return nil
    }
}
