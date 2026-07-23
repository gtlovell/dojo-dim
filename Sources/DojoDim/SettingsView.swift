import AppKit
import Carbon
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @ObservedObject var settingsStore: SettingsStore
    @ObservedObject var appState: AppState

    var body: some View {
        Form {
            Section("Mode") {
                Picker("Active Mode", selection: modeBinding) {
                    ForEach(AppMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Overlay") {
                valueSlider(
                    title: "Dim Opacity",
                    value: binding(\.dimOpacity),
                    range: 0.15...0.9,
                    display: "\(Int(settingsStore.settings.dimOpacity * 100))%"
                )
                valueSlider(
                    title: "Spotlight Radius",
                    value: binding(\.spotlightRadius),
                    range: 80...420,
                    display: "\(Int(settingsStore.settings.spotlightRadius)) px"
                )
                valueSlider(
                    title: "Feather",
                    value: binding(\.feather),
                    range: 0...220,
                    display: "\(Int(settingsStore.settings.feather)) px"
                )
                Toggle("Apply to all displays", isOn: binding(\.allDisplays))
            }

            Section("Present") {
                valueSlider(
                    title: "Click Ripple Duration",
                    value: binding(\.rippleDuration),
                    range: 0.2...1.4,
                    display: String(format: "%.2fs", settingsStore.settings.rippleDuration)
                )
                valueSlider(
                    title: "Ripple Red",
                    value: binding(\.rippleRed),
                    range: 0...1,
                    display: "\(Int(settingsStore.settings.rippleRed * 255))"
                )
                valueSlider(
                    title: "Ripple Green",
                    value: binding(\.rippleGreen),
                    range: 0...1,
                    display: "\(Int(settingsStore.settings.rippleGreen * 255))"
                )
                valueSlider(
                    title: "Ripple Blue",
                    value: binding(\.rippleBlue),
                    range: 0...1,
                    display: "\(Int(settingsStore.settings.rippleBlue * 255))"
                )
            }

            Section("Shortcuts") {
                HotKeyEditor(
                    title: "Dim Toggle",
                    hotKey: hotKeyBinding(\.dimHotKey)
                )
                HotKeyEditor(
                    title: "Present Toggle",
                    hotKey: hotKeyBinding(\.presentHotKey)
                )
                Button("Reset Shortcuts") {
                    settingsStore.resetHotKeys()
                }
            }

            Section("System") {
                Toggle("Launch at login", isOn: launchAtLoginBinding)
                HStack {
                    Text("Accessibility")
                    Spacer()
                    Text(PermissionsController.isAccessibilityTrusted ? "Granted" : "Not granted")
                        .foregroundStyle(PermissionsController.isAccessibilityTrusted ? .green : .secondary)
                    Button("Open Settings") {
                        PermissionsController.openAccessibilitySettings()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(18)
        .frame(minWidth: 520, minHeight: 620)
    }

    private var modeBinding: Binding<AppMode> {
        Binding(
            get: { appState.mode },
            set: { appState.setMode($0) }
        )
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.launchAtLogin },
            set: { enabled in
                settingsStore.update { $0.launchAtLogin = enabled }
                LaunchAtLoginController.setEnabled(enabled)
            }
        )
    }

    private func binding(_ keyPath: WritableKeyPath<OverlaySettings, Double>) -> Binding<Double> {
        Binding(
            get: { settingsStore.settings[keyPath: keyPath] },
            set: { newValue in settingsStore.update { $0[keyPath: keyPath] = newValue } }
        )
    }

    private func binding(_ keyPath: WritableKeyPath<OverlaySettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { settingsStore.settings[keyPath: keyPath] },
            set: { newValue in settingsStore.update { $0[keyPath: keyPath] = newValue } }
        )
    }

    private func hotKeyBinding(_ keyPath: WritableKeyPath<OverlaySettings, HotKey>) -> Binding<HotKey> {
        Binding(
            get: { settingsStore.settings[keyPath: keyPath] },
            set: { newValue in settingsStore.update { $0[keyPath: keyPath] = newValue } }
        )
    }

    private func valueSlider(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        display: String
    ) -> some View {
        HStack {
            Text(title)
            Slider(value: value, in: range)
            Text(display)
                .monospacedDigit()
                .frame(width: 64, alignment: .trailing)
        }
    }
}

private struct HotKeyEditor: View {
    let title: String
    @Binding var hotKey: HotKey

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Text(hotKey.displayString)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            HStack {
                Picker("Key", selection: keyCharacterBinding) {
                    ForEach(HotKey.availableCharacters, id: \.self) { character in
                        Text(character).tag(character)
                    }
                }
                .frame(width: 120)

                Toggle("Control", isOn: modifierBinding(UInt32(controlKey)))
                Toggle("Option", isOn: modifierBinding(UInt32(optionKey)))
                Toggle("Shift", isOn: modifierBinding(UInt32(shiftKey)))
                Toggle("Command", isOn: modifierBinding(UInt32(cmdKey)))
            }
        }
    }

    private var keyCharacterBinding: Binding<String> {
        Binding(
            get: { hotKey.keyCharacter },
            set: { character in
                guard let keyCode = HotKey.keyCode(for: character) else { return }
                hotKey.keyCharacter = character
                hotKey.keyCode = keyCode
            }
        )
    }

    private func modifierBinding(_ modifier: UInt32) -> Binding<Bool> {
        Binding(
            get: { hotKey.modifiers & modifier != 0 },
            set: { isOn in
                if isOn {
                    hotKey.modifiers |= modifier
                } else {
                    hotKey.modifiers &= ~modifier
                }
            }
        )
    }
}

enum LaunchAtLoginController {
    static func setEnabled(_ enabled: Bool) {
        guard #available(macOS 13.0, *) else { return }
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
        } catch {
            NSLog("Unable to update launch-at-login: \(error.localizedDescription)")
        }
    }
}
