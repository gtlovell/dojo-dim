import AppKit

final class OverlayController {
    private let appState: AppState
    private let settingsStore: SettingsStore
    private var panels: [OverlayPanel] = []
    private var timer: Timer?
    private var mouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var clickMonitor: Any?
    private var localClickMonitor: Any?
    private var lastAllDisplays: Bool
    private var workspaceObserver: NSObjectProtocol?
    private var screenObserver: NSObjectProtocol?

    private var cursorLocation = NSEvent.mouseLocation
    private var frontmostWindowRects: [CGRect] = []
    private var ripples: [ClickRipple] = []

    init(appState: AppState, settingsStore: SettingsStore) {
        self.appState = appState
        self.settingsStore = settingsStore
        self.lastAllDisplays = settingsStore.settings.allDisplays

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.rebuildPanelsIfActive()
        }

        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.updateFrontmostWindows()
            self?.render()
        }
    }

    deinit {
        stop()
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
        }
    }

    func applyCurrentMode() {
        if appState.mode == .off {
            stop()
        } else {
            ensurePanels()
            updateFrontmostWindows()
            installEventMonitors()
            startTimer()
            panels.forEach { $0.orderFrontRegardless() }
            render()
        }
    }

    func settingsDidChange() {
        // Panels only depend on which screens they cover; rebuilding them on
        // every slider tick would close/reopen every overlay window.
        let allDisplays = settingsStore.settings.allDisplays
        if allDisplays != lastAllDisplays {
            lastAllDisplays = allDisplays
            rebuildPanelsIfActive()
        }
        render()
    }

    func stop() {
        stopTimer()
        removeEventMonitors()
        panels.forEach { $0.close() }
        panels.removeAll()
        ripples.removeAll()
    }

    private func rebuildPanelsIfActive() {
        guard appState.mode != .off else { return }
        panels.forEach { $0.close() }
        panels.removeAll()
        ensurePanels()
        panels.forEach { $0.orderFrontRegardless() }
        render()
    }

    private func ensurePanels() {
        guard panels.isEmpty else { return }
        let screens = settingsStore.settings.allDisplays ? NSScreen.screens : [NSScreen.main].compactMap { $0 }
        panels = screens.map { OverlayPanel(screen: $0) }
    }

    private func installEventMonitors() {
        let mouseEvents: NSEvent.EventTypeMask = [
            .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged
        ]
        if mouseMonitor == nil {
            mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: mouseEvents) { [weak self] _ in
                self?.cursorLocation = NSEvent.mouseLocation
                self?.render()
            }
        }
        // Global monitors do not see events routed to this app, so track the
        // cursor with a local monitor while Dojo Dim itself is frontmost.
        if localMouseMonitor == nil {
            localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: mouseEvents) { [weak self] event in
                self?.cursorLocation = NSEvent.mouseLocation
                self?.render()
                return event
            }
        }

        guard appState.mode == .present else {
            removeClickMonitors()
            return
        }

        if clickMonitor == nil {
            clickMonitor = NSEvent.addGlobalMonitorForEvents(
                matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { [weak self] _ in
                self?.addRipple(at: NSEvent.mouseLocation)
            }
        }
        if localClickMonitor == nil {
            localClickMonitor = NSEvent.addLocalMonitorForEvents(
                matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
            ) { [weak self] event in
                self?.addRipple(at: NSEvent.mouseLocation)
                return event
            }
        }
    }

    private func removeEventMonitors() {
        if let mouseMonitor {
            NSEvent.removeMonitor(mouseMonitor)
            self.mouseMonitor = nil
        }
        if let localMouseMonitor {
            NSEvent.removeMonitor(localMouseMonitor)
            self.localMouseMonitor = nil
        }
        removeClickMonitors()
    }

    private func removeClickMonitors() {
        if let clickMonitor {
            NSEvent.removeMonitor(clickMonitor)
            self.clickMonitor = nil
        }
        if let localClickMonitor {
            NSEvent.removeMonitor(localClickMonitor)
            self.localClickMonitor = nil
        }
    }

    private func startTimer() {
        stopTimer()
        // Present mode animates ripples, so it ticks at 60 fps; the other modes
        // are driven by the mouse monitors and only need a slow fallback/poll.
        let interval: TimeInterval
        switch appState.mode {
        case .present:
            interval = 1.0 / 60.0
        case .frontmostApp:
            interval = 0.15
        default:
            interval = 0.25
        }
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        cursorLocation = NSEvent.mouseLocation
        if appState.mode == .frontmostApp {
            updateFrontmostWindows()
        }
        let duration = settingsStore.settings.rippleDuration
        let now = Date()
        ripples.removeAll { now.timeIntervalSince($0.startDate) > duration }
        render()
    }

    private func addRipple(at location: CGPoint) {
        ripples.append(ClickRipple(location: location, startDate: Date()))
        render()
    }

    private func render() {
        let settings = settingsStore.settings
        let mode = appState.mode
        let rects = mode == .frontmostApp ? frontmostWindowRects : []
        for panel in panels {
            panel.overlayView.update(
                mode: mode,
                settings: settings,
                cursorLocation: cursorLocation,
                windowRects: rects,
                ripples: ripples
            )
        }
    }

    private func updateFrontmostWindows() {
        guard appState.mode == .frontmostApp else { return }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            frontmostWindowRects = []
            appState.setWarning("No frontmost application windows found; using cursor spotlight.")
            return
        }

        frontmostWindowRects = WindowGeometry.visibleWindowRects(for: app.processIdentifier)
        appState.setWarning(frontmostWindowRects.isEmpty ? "No frontmost application windows found; using cursor spotlight." : nil)
    }
}
