#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/^MM_VERSION=//p' .env)
test -n "$version"
test "${1:-$version}" = "$version"
mkdir -p dist
zip -j -q -FS "dist/modelmorphosis-$version.zip" compose.yaml .env README.md
