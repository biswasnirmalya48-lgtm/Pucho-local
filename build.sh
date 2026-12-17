#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

PRODUCT="Pucho"
SCHEME="Pucho"
BUILD_TYPE="release"
SDK_DIR="/Library/Developer/CommandLineTools/SDKs/MacOSX27.2.sdk"

BINARY=".build/release/${PRODUCT}"
WRAPPER="${PRODUCT}.app"

OUTDIR="${WRAPPER}/Contents/MacOS"

mkdir -p "${WRAPPER}/Contents/MacOS"
mkdir -p "${WRAPPER}/Contents/Resources"

cp "${BINARY}" "${OUTDIR}/${PRODUCT}"

cp -n /usr/share/swift/wmo/*.swiftopt "${WRAPPER}/Contents/Resources/" 2>/dev/null || true

cp "AppIcon.icns" "${WRAPPER}/Contents/Resources/AppIcon.icns"

INFO="${WRAPPER}/Contents/Info.plist"
cat > "${INFO}" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${BUNDLE_EXECUTABLE}</string>
    <key>CFBundleIdentifier</key>
    <string>ai.pucho.app</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Pucho</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.3</string>
    <key>CFBundleVersion</key>
    <string>3</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHumanReadableCopyrightString</key>
    <string>© 2026 Pucho</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>Pucho uses the microphone for voice messages.</string>
    <key>NSSpeechRecognitionUsageDescription</key>
    <string>Pucho turns your voice into text on this Mac.</string>
</dict>
</plist>
PLIST

sed -i '' "s/\${BUNDLE_EXECUTABLE}/${PRODUCT}/g" "${INFO}"

codesign --force --deep --sign - --identifier "ai.pucho.app" "${WRAPPER}"

codesign --force --deep --sign - --identifier "ai.pucho.app" "${WRAPPER}"

echo "Built ${WRAPPER}"
