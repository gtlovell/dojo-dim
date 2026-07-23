import AppKit

enum MenuBarIcon {
    static func image() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size)
        image.lockFocus()

        NSColor.black.setStroke()
        NSColor.black.setFill()

        let outerRect = NSRect(x: 2.5, y: 2.5, width: 13, height: 13)
        let outerPath = NSBezierPath(ovalIn: outerRect)
        outerPath.lineWidth = 1.8
        outerPath.stroke()

        let dimArc = NSBezierPath()
        dimArc.appendArc(
            withCenter: NSPoint(x: 9, y: 9),
            radius: 5.2,
            startAngle: 215,
            endAngle: 35,
            clockwise: true
        )
        dimArc.lineWidth = 3.0
        dimArc.lineCapStyle = .round
        dimArc.stroke()

        let spotlightPath = NSBezierPath(ovalIn: NSRect(x: 7, y: 7, width: 4, height: 4))
        spotlightPath.fill()

        image.unlockFocus()
        image.isTemplate = true
        image.accessibilityDescription = "Dojo Dim"
        return image
    }
}
