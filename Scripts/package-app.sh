#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="Dojo Dim"
ARTIFACT_BASENAME="Dojo-Dim"
BINARY_NAME="DojoDim"

BUILD_CONFIG="release"
UNIVERSAL=false
CREATE_ZIP=false
CREATE_DMG=false
NOTARIZE=false
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
NOTARY_PROFILE="${NOTARY_PROFILE:-}"
VERSION_OVERRIDE=""
BUILD_NUMBER_OVERRIDE=""

usage() {
  cat <<'EOF'
Usage: Scripts/package-app.sh [debug|release] [options]

Options:
  -c, --config <debug|release>  Build configuration (default: release)
  --universal                   Build universal binary (arm64 + x86_64)
  --version <semver>            Override CFBundleShortVersionString in bundle
  --build-number <number>       Override CFBundleVersion in bundle
  --sign <identity>             Codesign identity (default: "-" ad-hoc, or $SIGN_IDENTITY)
  --zip                         Create dist/Dojo-Dim-<version>.zip
  --dmg                         Create dist/Dojo-Dim-<version>.dmg (with /Applications link)
  --notarize                    Notarize and staple using $NOTARY_PROFILE (requires Developer ID)
  -h, --help                    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    debug|release)
      BUILD_CONFIG="$1"
      shift
      ;;
    -c|--config)
      BUILD_CONFIG="$2"
      shift 2
      ;;
    --universal)
      UNIVERSAL=true
      shift
      ;;
    --version)
      VERSION_OVERRIDE="$2"
      shift 2
      ;;
    --build-number)
      BUILD_NUMBER_OVERRIDE="$2"
      shift 2
      ;;
    --sign)
      SIGN_IDENTITY="$2"
      shift 2
      ;;
    --zip)
      CREATE_ZIP=true
      shift
      ;;
    --dmg)
      CREATE_DMG=true
      shift
      ;;
    --notarize)
      NOTARIZE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ "$BUILD_CONFIG" != "debug" && "$BUILD_CONFIG" != "release" ]]; then
  echo "Invalid build configuration: $BUILD_CONFIG (expected debug or release)" >&2
  exit 2
fi

if [[ "$NOTARIZE" == true ]]; then
  if [[ "$SIGN_IDENTITY" == "-" ]]; then
    echo "Notarization requires a Developer ID signing identity (--sign or SIGN_IDENTITY)." >&2
    exit 1
  fi
  if [[ -z "$NOTARY_PROFILE" ]]; then
    echo "Notarization requires NOTARY_PROFILE to be set (configured via xcrun notarytool store-credentials)." >&2
    exit 1
  fi
fi

cd "$ROOT_DIR"

BUILD_ARGS=(-c "$BUILD_CONFIG")
if [[ "$UNIVERSAL" == true ]]; then
  BUILD_ARGS+=(--arch arm64 --arch x86_64)
fi
if [[ -n "${SWIFT_BUILD_EXTRA_ARGS:-}" ]]; then
  # shellcheck disable=SC2206
  EXTRA_ARGS=($SWIFT_BUILD_EXTRA_ARGS)
  BUILD_ARGS+=("${EXTRA_ARGS[@]}")
fi

echo "==> Building $BINARY_NAME ($BUILD_CONFIG$( [[ "$UNIVERSAL" == true ]] && echo ", universal" ))"
swift build "${BUILD_ARGS[@]}"

BIN_DIR="$(swift build "${BUILD_ARGS[@]}" --show-bin-path)"
BINARY_PATH="$BIN_DIR/$BINARY_NAME"
if [[ ! -x "$BINARY_PATH" ]]; then
  echo "Built binary not found at $BINARY_PATH" >&2
  exit 1
fi

DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$APP_NAME.app"
PLIST_PATH="$APP_DIR/Contents/Info.plist"
ICON_DST="$APP_DIR/Contents/Resources/AppIcon.icns"

echo "==> Assembling $APP_DIR"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

printf 'APPL????' > "$APP_DIR/Contents/PkgInfo"
cp "$ROOT_DIR/Resources/Info.plist" "$PLIST_PATH"
cp "$BINARY_PATH" "$APP_DIR/Contents/MacOS/$BINARY_NAME"
chmod +x "$APP_DIR/Contents/MacOS/$BINARY_NAME"

if [[ -n "$VERSION_OVERRIDE" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION_OVERRIDE" "$PLIST_PATH"
fi
if [[ -n "$BUILD_NUMBER_OVERRIDE" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER_OVERRIDE" "$PLIST_PATH"
fi
plutil -lint "$PLIST_PATH" >/dev/null

APP_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST_PATH")"

if [[ -f "$ROOT_DIR/Resources/AppIcon.icns" ]]; then
  cp "$ROOT_DIR/Resources/AppIcon.icns" "$ICON_DST"
else
  echo "==> Generating AppIcon.icns"
  swift "$ROOT_DIR/Scripts/generate-icon.swift" "$ICON_DST"
fi

if command -v codesign >/dev/null 2>&1; then
  SIGN_ARGS=(--force --deep --sign "$SIGN_IDENTITY")
  if [[ "$SIGN_IDENTITY" != "-" ]]; then
    SIGN_ARGS+=(--options runtime --timestamp)
  fi
  echo "==> Signing $APP_NAME.app (identity: $SIGN_IDENTITY)"
  codesign "${SIGN_ARGS[@]}" "$APP_DIR"
  codesign --verify --deep --strict "$APP_DIR"
fi

ZIP_PATH="$DIST_DIR/$ARTIFACT_BASENAME-$APP_VERSION.zip"
DMG_PATH="$DIST_DIR/$ARTIFACT_BASENAME-$APP_VERSION.dmg"

if [[ "$CREATE_ZIP" == true ]] || [[ "$NOTARIZE" == true && "$CREATE_DMG" == false ]]; then
  echo "==> Creating $ZIP_PATH"
  rm -f "$ZIP_PATH"
  ditto -c -k --keepParent "$APP_DIR" "$ZIP_PATH"
fi

if [[ "$CREATE_DMG" == true ]]; then
  echo "==> Creating $DMG_PATH"
  rm -f "$DMG_PATH"
  DMG_STAGE="$(mktemp -d "${TMPDIR:-/tmp}/dojo-dim-dmg.XXXXXX")"
  trap 'rm -rf "$DMG_STAGE"' EXIT
  cp -R "$APP_DIR" "$DMG_STAGE/"
  ln -s /Applications "$DMG_STAGE/Applications"
  hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$DMG_STAGE" \
    -ov \
    -format UDZO \
    "$DMG_PATH" >/dev/null
  if [[ "$SIGN_IDENTITY" != "-" ]]; then
    codesign --force --sign "$SIGN_IDENTITY" --timestamp "$DMG_PATH"
  fi
fi

if [[ "$NOTARIZE" == true ]]; then
  NOTARY_TARGET="$ZIP_PATH"
  if [[ "$CREATE_DMG" == true ]]; then
    NOTARY_TARGET="$DMG_PATH"
  fi
  echo "==> Submitting $NOTARY_TARGET for notarization (profile: $NOTARY_PROFILE)"
  xcrun notarytool submit "$NOTARY_TARGET" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "==> Stapling notarization ticket"
  xcrun stapler staple "$APP_DIR"
  if [[ "$CREATE_DMG" == true ]]; then
    xcrun stapler staple "$DMG_PATH"
  fi
  if [[ "$CREATE_ZIP" == true ]]; then
    rm -f "$ZIP_PATH"
    ditto -c -k --keepParent "$APP_DIR" "$ZIP_PATH"
  fi
fi

echo "==> Done"
echo "App: $APP_DIR"
if [[ -f "$ZIP_PATH" && "$CREATE_ZIP" == true ]]; then
  echo "ZIP: $ZIP_PATH"
fi
if [[ -f "$DMG_PATH" && "$CREATE_DMG" == true ]]; then
  echo "DMG: $DMG_PATH"
fi
