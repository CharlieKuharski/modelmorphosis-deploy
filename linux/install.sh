#!/bin/sh
set -eu
cd "$(dirname "$0")"
base="${XDG_DATA_HOME:-$HOME/.local/share}"
dest="$base/modelmorphosis/launcher"
mkdir -p "$dest" "$base/applications"
cp launcher.sh version.env compose.yaml avatar.png "$dest/"
cat > "$dest/open" <<'SCRIPT'
#!/bin/sh
exec "$(dirname "$0")/launcher.sh" start
SCRIPT
chmod +x "$dest/open"
cat > "$base/applications/modelmorphosis.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ModelMorphosis
Exec="$dest/open"
Icon=$dest/avatar.png
Terminal=false
DESKTOP
exec "$dest/open"
