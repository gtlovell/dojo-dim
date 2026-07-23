import Foundation

final class SettingsStore: ObservableObject {
    @Published private(set) var settings: OverlaySettings

    var onChange: (() -> Void)?

    private let defaults: UserDefaults
    private let key = "DojoDim.OverlaySettings"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(OverlaySettings.self, from: data) {
            settings = decoded
        } else {
            settings = OverlaySettings()
        }
    }

    func update(_ apply: (inout OverlaySettings) -> Void) {
        var copy = settings
        apply(&copy)
        guard copy != settings else { return }
        settings = copy
        save()
        onChange?()
    }

    func resetHotKeys() {
        update {
            $0.dimHotKey = .defaultDim
            $0.presentHotKey = .defaultPresent
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
