#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/ModelMorphosis.app"
osacompile -l JavaScript -o "$app" macos/launcher.js
resources="$app/Contents/Resources"
cp scripts/launcher.sh compose.yaml "$resources/"
cp .env "$resources/version.env"
plist="$app/Contents/Info.plist"
/usr/libexec/PlistBuddy -c 'Add CFBundleIdentifier string com.kahashima.modelmorphosis' "$plist"
cp macos/modelmorphosis.icns "$resources/applet.icns"
codesign --force --sign - "$app"
ln -s /Applications "$tmp/Applications"
mkdir -p dist
hdiutil create -ov -srcfolder "$tmp" -format UDZO -volname ModelMorphosis dist/ModelMorphosis.dmg
