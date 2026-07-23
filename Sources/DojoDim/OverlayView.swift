import AppKit

struct ClickRipple: Equatable {
    let location: CGPoint
    let startDate: Date
}

final class OverlayView: NSView {
    private let screenFrame: CGRect
    private var mode: AppMode = .off
    private var settings = OverlaySettings()
    private var cursorLocation = NSEvent.mouseLocation
    private var windowRects: [CGRect] = []
    private var ripples: [ClickRipple] = []

    init(screenFrame: CGRect) {
        self.screenFrame = screenFrame
        super.init(frame: CGRect(origin: .zero, size: screenFrame.size))
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(
        mode: AppMode,
        settings: OverlaySettings,
        cursorLocation: CGPoint,
        windowRects: [CGRect],
        ripples: [ClickRipple]
    ) {
        let changed = mode != self.mode
            || settings != self.settings
            || cursorLocation != self.cursorLocation
            || windowRects != self.windowRects
            || ripples != self.ripples
        self.mode = mode
        self.settings = settings
        self.cursorLocation = cursorLocation
        self.windowRects = windowRects
        self.ripples = ripples
        // Active ripples animate with time, so they need redraws even when inputs are equal.
        if changed || !ripples.isEmpty {
            needsDisplay = true
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard mode != .off, let context = NSGraphicsContext.current?.cgContext else { return }

        context.setFillColor(NSColor.black.withAlphaComponent(settings.dimOpacity).cgColor)
        context.fill(bounds)

        switch mode {
        case .off:
            break
        case .cursorSpotlight, .present:
            punchSpotlight(in: context, at: localPoint(for: cursorLocation))
        case .frontmostApp:
            if windowRects.isEmpty {
                punchSpotlight(in: context, at: localPoint(for: cursorLocation))
            } else {
                punchWindowRects(in: context)
            }
        }

        if mode == .present {
            drawRipples(in: context)
        }
    }

    private static let featherGradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [
            NSColor.black.withAlphaComponent(1.0).cgColor,
            NSColor.black.withAlphaComponent(0.0).cgColor
        ] as CFArray,
        locations: [0.0, 1.0]
    )

    private func punchSpotlight(in context: CGContext, at center: CGPoint) {
        let radius = settings.spotlightRadius
        let feather = max(0, settings.feather)
        context.saveGState()
        context.setBlendMode(.destinationOut)
        context.setFillColor(NSColor.black.cgColor)
        context.fillEllipse(in: CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        ))

        if feather > 0 {
            if let gradient = Self.featherGradient {
                context.drawRadialGradient(
                    gradient,
                    startCenter: center,
                    startRadius: radius,
                    endCenter: center,
                    endRadius: radius + feather,
                    options: [.drawsAfterEndLocation]
                )
            }
        }
        context.restoreGState()
    }

    private func punchWindowRects(in context: CGContext) {
        context.saveGState()
        context.setBlendMode(.destinationOut)
        context.setFillColor(NSColor.black.cgColor)
        for rect in windowRects {
            let localRect = rect.offsetBy(dx: -screenFrame.minX, dy: -screenFrame.minY)
            guard localRect.intersects(bounds) else { continue }
            let visibleRect = localRect.insetBy(dx: -8, dy: -8)
            let path = CGPath(roundedRect: visibleRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
            context.addPath(path)
            context.fillPath()
        }
        context.restoreGState()
    }

    private func drawRipples(in context: CGContext) {
        let duration = max(0.1, settings.rippleDuration)
        let now = Date()
        for ripple in ripples {
            let progress = min(max(now.timeIntervalSince(ripple.startDate) / duration, 0), 1)
            let alpha = settings.rippleAlpha * (1 - progress)
            guard alpha > 0 else { continue }
            let radius = 24 + 78 * progress
            let point = localPoint(for: ripple.location)
            context.setStrokeColor(NSColor(
                calibratedRed: settings.rippleRed,
                green: settings.rippleGreen,
                blue: settings.rippleBlue,
                alpha: alpha
            ).cgColor)
            context.setLineWidth(5 * (1 - progress) + 1)
            context.strokeEllipse(in: CGRect(
                x: point.x - radius,
                y: point.y - radius,
                width: radius * 2,
                height: radius * 2
            ))
        }
    }

    private func localPoint(for globalPoint: CGPoint) -> CGPoint {
        CGPoint(x: globalPoint.x - screenFrame.minX, y: globalPoint.y - screenFrame.minY)
    }
}
