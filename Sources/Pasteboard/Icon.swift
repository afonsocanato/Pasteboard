import AppKit

enum Icon {
    /// Template glyph for the menu bar: clipboard with a clip and text lines.
    static func menuBar() -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            let board = NSBezierPath(roundedRect: NSRect(x: 3.5, y: 1.75, width: 11, height: 13.5),
                                     xRadius: 2.4, yRadius: 2.4)
            board.lineWidth = 1.4
            board.stroke()
            NSBezierPath(roundedRect: NSRect(x: 6.25, y: 13, width: 5.5, height: 3.4),
                         xRadius: 1.4, yRadius: 1.4).fill()
            for (y, w) in [(9.2, 6.0), (6.6, 6.0), (4.0, 3.6)] as [(CGFloat, CGFloat)] {
                NSBezierPath(roundedRect: NSRect(x: 6, y: y, width: w, height: 1.2),
                             xRadius: 0.6, yRadius: 0.6).fill()
            }
            return true
        }
        img.isTemplate = true
        return img
    }
}
