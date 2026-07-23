# Dojo Dim

Dojo Dim is a local-first macOS menu bar utility that dims the desktop around the cursor, dims inactive apps, and adds a presentation click ripple.

## Build

```sh
swift build
```

## Package a Local App

```sh
Scripts/package-app.sh
```

The packaged app is written to `dist/Dojo Dim.app`. An app icon is automatically generated from `Scripts/generate-icon.swift` unless a custom `Resources/AppIcon.icns` file is present.

### Packaging Options

```sh
# Debug bundle
Scripts/package-app.sh --config debug

# Universal (arm64 + x86_64) release bundle + ZIP & DMG
Scripts/package-app.sh --universal --zip --dmg

# Developer ID signing and notarization
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE="dojo-notary" \
Scripts/package-app.sh --universal --dmg --notarize
```

Run `Scripts/package-app.sh --help` for all options (`--version`, `--build-number`, `--sign`, `--zip`, `--dmg`, `--notarize`).

## Controls

- `Control+Option+Command+D`: toggle the last dimming mode.
- `Control+Option+Command+P`: toggle Present mode.
- Menu bar icon: switch between Off, Cursor Spotlight, Frontmost App, and Present.
- Settings: adjust opacity, radius, feathering, ripple color/duration, displays, shortcuts, launch at login, and Accessibility status.

## Notes

The app does not capture screen pixels and does not use ScreenCaptureKit. The overlay is click-through and immediately disappears when switched Off.
