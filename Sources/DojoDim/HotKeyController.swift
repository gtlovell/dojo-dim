import Carbon
import Foundation

final class HotKeyController {
    private enum Command: UInt32 {
        case toggleDim = 1
        case togglePresent = 2
    }

    private let appState: AppState
    private let settingsStore: SettingsStore
    private var eventHandler: EventHandlerRef?
    private var registeredHotKeys: [EventHotKeyRef] = []
    private var registeredConfiguration: [HotKey] = []

    init(appState: AppState, settingsStore: SettingsStore) {
        self.appState = appState
        self.settingsStore = settingsStore
    }

    func install() {
        installEventHandlerIfNeeded()
        registerConfiguredHotKeys()
    }

    func uninstall() {
        registeredHotKeys.forEach { UnregisterEventHotKey($0) }
        registeredHotKeys.removeAll()
        registeredConfiguration.removeAll()
        if let eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
    }

    func settingsDidChange() {
        // Settings change on every slider tick; only touch the Carbon
        // registrations when the hotkeys themselves changed.
        let configuration = [settingsStore.settings.dimHotKey, settingsStore.settings.presentHotKey]
        guard configuration != registeredConfiguration else { return }
        registeredHotKeys.forEach { UnregisterEventHotKey($0) }
        registeredHotKeys.removeAll()
        registerConfiguredHotKeys()
    }

    private func installEventHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return noErr }
                let controller = Unmanaged<HotKeyController>
                    .fromOpaque(userData)
                    .takeUnretainedValue()
                controller.handle(event: event)
                return noErr
            },
            1,
            &eventType,
            userData,
            &eventHandler
        )
    }

    private func registerConfiguredHotKeys() {
        registeredConfiguration = [settingsStore.settings.dimHotKey, settingsStore.settings.presentHotKey]
        register(settingsStore.settings.dimHotKey, command: .toggleDim)
        register(settingsStore.settings.presentHotKey, command: .togglePresent)
    }

    private func register(_ hotKey: HotKey, command: Command) {
        guard hotKey.hasUsableModifiers else { return }
        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: fourCharacterCode("DJDM"), id: command.rawValue)
        let status = RegisterEventHotKey(
            hotKey.keyCode,
            hotKey.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if status == noErr, let hotKeyRef {
            registeredHotKeys.append(hotKeyRef)
        }
    }

    private func handle(event: EventRef) {
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        guard status == noErr, let command = Command(rawValue: hotKeyID.id) else { return }
        DispatchQueue.main.async { [weak appState] in
            switch command {
            case .toggleDim:
                appState?.toggleDim()
            case .togglePresent:
                appState?.togglePresent()
            }
        }
    }
}

private func fourCharacterCode(_ string: String) -> OSType {
    var result: UInt32 = 0
    for scalar in string.unicodeScalars.prefix(4) {
        result = (result << 8) + scalar.value
    }
    return result
}
