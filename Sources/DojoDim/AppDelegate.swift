import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settingsStore = SettingsStore()
    private lazy var appState = AppState(settingsStore: settingsStore)

    private var overlayController: OverlayController?
    private var hotKeyController: HotKeyController?
    private var statusMenuController: StatusMenuController?
    private var settingsWindowController: SettingsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSLog("Dojo Dim did finish launching")
        // Menu-bar utility: no Dock icon (matches LSUIElement in Info.plist).
        NSApp.setActivationPolicy(.accessory)

        let overlayController = OverlayController(appState: appState, settingsStore: settingsStore)
        let hotKeyController = HotKeyController(appState: appState, settingsStore: settingsStore)
        let settingsWindowController = SettingsWindowController(
            settingsStore: settingsStore,
            appState: appState
        )
        let statusMenuController = StatusMenuController(
            appState: appState,
            settingsStore: settingsStore,
            showSettings: { [weak settingsWindowController] in
                settingsWindowController?.show()
            }
        )

        appState.onChange = { [weak overlayController, weak statusMenuController] in
            overlayController?.applyCurrentMode()
            statusMenuController?.refresh()
        }
        settingsStore.onChange = { [weak overlayController, weak hotKeyController, weak statusMenuController] in
            overlayController?.settingsDidChange()
            hotKeyController?.settingsDidChange()
            statusMenuController?.refresh()
        }

        self.overlayController = overlayController
        self.hotKeyController = hotKeyController
        self.statusMenuController = statusMenuController
        self.settingsWindowController = settingsWindowController

        hotKeyController.install()
        overlayController.applyCurrentMode()
        statusMenuController.refresh()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            settingsWindowController.show()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyController?.uninstall()
        overlayController?.stop()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindowController?.show()
        return true
    }
}
