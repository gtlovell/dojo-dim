import AppKit
import SwiftUI

final class SettingsWindowController {
    private let settingsStore: SettingsStore
    private let appState: AppState
    private var window: NSWindow?

    init(settingsStore: SettingsStore, appState: AppState) {
        self.settingsStore = settingsStore
        self.appState = appState
    }

    func show() {
        if window == nil {
            let content = SettingsView(
                settingsStore: settingsStore,
                appState: appState
            )
            let hostingView = NSHostingView(rootView: content)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 620),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Dojo Dim Settings"
            window.contentView = hostingView
            window.center()
            window.isReleasedWhenClosed = false
            self.window = window
        }

        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
