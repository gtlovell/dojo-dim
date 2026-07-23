import Foundation

final class AppState: ObservableObject {
    @Published private(set) var mode: AppMode = .off
    @Published var statusWarning: String?

    var onChange: (() -> Void)?

    private let settingsStore: SettingsStore
    private var lastDimMode: AppMode = .cursorSpotlight

    init(settingsStore: SettingsStore) {
        self.settingsStore = settingsStore
    }

    func setMode(_ nextMode: AppMode) {
        guard mode != nextMode else { return }
        if nextMode != .off {
            lastDimMode = nextMode == .present ? .cursorSpotlight : nextMode
        }
        mode = nextMode
        statusWarning = nil
        onChange?()
    }

    func toggleDim() {
        if mode == .off {
            setMode(lastDimMode)
        } else {
            setMode(.off)
        }
    }

    func togglePresent() {
        setMode(mode == .present ? .off : .present)
    }

    func setWarning(_ warning: String?) {
        guard statusWarning != warning else { return }
        statusWarning = warning
        onChange?()
    }
}
