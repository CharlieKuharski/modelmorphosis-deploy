#!/bin/sh
set -eu
cd "$(dirname "$0")"
base="${XDG_DATA_HOME:-$HOME/.local/share}"
dest="$base/modelmorphosis/launcher"
mkdir -p "$dest" "$base/applications"
cp launcher.sh version.env compose.yaml avatar.png "$dest/"
cat > "$dest/open" <<'SCRIPT'
#!/bin/sh
case ${1:-} in modelmorphosis://update|modelmorphosis://update/) mode=update;; '') mode=start;; *) exit 2;; esac
exec "$(dirname "$0")/launcher.sh" "$mode"
SCRIPT
chmod +x "$dest/open"
cat > "$base/applications/modelmorphosis.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ModelMorphosis
Exec="$dest/open" %u
Icon=$dest/avatar.png
Terminal=true
MimeType=x-scheme-handler/modelmorphosis;
DESKTOP
xdg-mime default modelmorphosis.desktop x-scheme-handler/modelmorphosis
exec "$dest/open"
