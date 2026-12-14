#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
root=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p dist
cp windows/modelmorphosis.ico windows/Launch.ps1 windows/installer.wxs compose.yaml "$tmp/"
cp .env "$tmp/version.env"
cd "$tmp"
mcs -target:winexe -r:System.Windows.Forms -win32icon:"$root/windows/modelmorphosis.ico" -out:ModelMorphosis.exe "$root/windows/Launcher.cs"
version=$(sed -n 's/^MM_VERSION=//p' version.env | cut -d- -f1)
wixl -a x64 -D "Version=$version" -o "$root/dist/ModelMorphosis-Windows-x64.msi" installer.wxs
