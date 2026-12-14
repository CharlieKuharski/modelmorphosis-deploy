#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
grep -q '^  updater:' compose.yaml
if grep -E 'modelmorphosis://|CFBundleURLTypes|URL Protocol|x-scheme-handler' windows/Launcher.cs windows/installer.wxs macos/build.sh macos/launcher.applescript linux/install.sh; then exit 1; fi
for icon in linux/avatar.png windows/modelmorphosis.ico macos/modelmorphosis.icns; do test -s "$icon"; done
