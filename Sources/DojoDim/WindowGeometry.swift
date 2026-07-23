import AppKit

enum WindowGeometry {
    static func visibleWindowRects(for processIdentifier: pid_t) -> [CGRect] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let infoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        // Quartz window coordinates are anchored at the top-left of the primary
        // display (the screen whose AppKit frame origin is (0, 0)), so the
        // y-flip must use the primary screen's height — not a union of all
        // screens, which differs whenever a display is arranged above it.
        let primaryScreenHeight = NSScreen.screens.first?.frame.maxY ?? 0

        return infoList.compactMap { info in
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t,
                  ownerPID == processIdentifier,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  layer == 0,
                  let alpha = info[kCGWindowAlpha as String] as? Double,
                  alpha > 0.02,
                  let bounds = info[kCGWindowBounds as String] as? [String: Any],
                  let rect = rect(from: bounds),
                  rect.width > 30,
                  rect.height > 30 else {
                return nil
            }
            return convertQuartzRectToAppKit(rect, primaryScreenHeight: primaryScreenHeight)
        }
    }

    private static func rect(from dictionary: [String: Any]) -> CGRect? {
        guard let x = number(dictionary["X"]),
              let y = number(dictionary["Y"]),
              let width = number(dictionary["Width"]),
              let height = number(dictionary["Height"]) else {
            return nil
        }
        return CGRect(x: x, y: y, width: width, height: height)
    }

    private static func number(_ value: Any?) -> CGFloat? {
        if let value = value as? CGFloat { return value }
        if let value = value as? Double { return CGFloat(value) }
        if let value = value as? Int { return CGFloat(value) }
        if let value = value as? NSNumber { return CGFloat(truncating: value) }
        return nil
    }

    private static func convertQuartzRectToAppKit(_ rect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        guard primaryScreenHeight > 0 else { return rect }
        return CGRect(
            x: rect.origin.x,
            y: primaryScreenHeight - rect.origin.y - rect.height,
            width: rect.width,
            height: rect.height
        )
    }
}
