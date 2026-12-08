#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
folder="$tmp/ModelMorphosis"
mkdir -p "$folder" dist
cp linux/install.sh scripts/launcher.sh compose.yaml linux/avatar.png "$folder/"
cp .env "$folder/version.env"
tar czf dist/ModelMorphosis-Linux.tar.gz -C "$tmp" ModelMorphosis
