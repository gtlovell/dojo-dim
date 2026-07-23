import AppKit

final class StatusMenuController {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let appState: AppState
    private let settingsStore: SettingsStore
    private let showSettings: () -> Void

    init(appState: AppState, settingsStore: SettingsStore, showSettings: @escaping () -> Void) {
        self.appState = appState
        self.settingsStore = settingsStore
        self.showSettings = showSettings

        if let button = statusItem.button {
            button.image = MenuBarIcon.image()
            button.toolTip = "Dojo Dim"
        }
    }

    func refresh() {
        let menu = NSMenu()
        menu.addItem(modeItem(.off))
        menu.addItem(modeItem(.cursorSpotlight))
        menu.addItem(modeItem(.frontmostApp))
        menu.addItem(modeItem(.present))

        if let warning = appState.statusWarning {
            menu.addItem(.separator())
            let warningItem = NSMenuItem(title: warning, action: nil, keyEquivalent: "")
            warningItem.isEnabled = false
            menu.addItem(warningItem)
        }

        menu.addItem(.separator())
        let dimShortcut = NSMenuItem(
            title: "Dim Toggle: \(settingsStore.settings.dimHotKey.displayString)",
            action: nil,
            keyEquivalent: ""
        )
        dimShortcut.isEnabled = false
        menu.addItem(dimShortcut)
        let presentShortcut = NSMenuItem(
            title: "Present Toggle: \(settingsStore.settings.presentHotKey.displayString)",
            action: nil,
            keyEquivalent: ""
        )
        presentShortcut.isEnabled = false
        menu.addItem(presentShortcut)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",", target: self))
        menu.addItem(NSMenuItem(title: "Quit Dojo Dim", action: #selector(quit), keyEquivalent: "q", target: self))
        statusItem.menu = menu
    }

    private func modeItem(_ mode: AppMode) -> NSMenuItem {
        let item = NSMenuItem(title: mode.title, action: #selector(selectMode(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = mode.rawValue
        item.state = appState.mode == mode ? .on : .off
        return item
    }

    @objc private func selectMode(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String,
              let mode = AppMode(rawValue: rawValue) else { return }
        appState.setMode(mode)
    }

    @objc private func openSettings() {
        showSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

private extension NSMenuItem {
    convenience init(title: String, action: Selector?, keyEquivalent: String, target: AnyObject) {
        self.init(title: title, action: action, keyEquivalent: keyEquivalent)
        self.target = target
    }
}
