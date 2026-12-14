#!/bin/sh
set -eu
root=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
# Run the real update branch with disposable state and no host Docker access.
sed 's|^PATH=.*|PATH="$HOME:$PATH"|' "$root/launcher.sh" > launcher.sh
export HOME="$tmp" MM_LAUNCH_LOCK=held XDG_DATA_HOME="$tmp"
cat > uname <<'SH'
#!/bin/sh
echo Linux
SH
cat > docker <<'SH'
#!/bin/sh
echo "$*" >> "$HOME/log"
case "$*" in
  *"ps -q "*) echo test-container;;
  *"Config.Env"*) echo MM_VERSION=1.0.0;;
  inspect*) echo sha256:abc;;
  *"port web"*) echo 127.0.0.1:15174;;
  *" pull") test "$scenario" != pull;;
  *" up "*) echo "$MM_VERSION" > "$HOME/version"; test "$scenario:$MM_VERSION" != start:2.0.0;;
esac
SH
cat > curl <<'SH'
#!/bin/sh
case "$*" in
  *releases/latest) echo https://example.org/v2.0.0;;
  *installed-version*) printf '{"version":"%s"}' "$(cat "$HOME/version")";;
  *health/live) test "$scenario:$(cat "$HOME/version")" != health:2.0.0;;
esac
SH
chmod +x uname docker curl
state="$tmp/modelmorphosis/runtime"
mkdir -p "$state"
export scenario
for scenario in pull start health success; do
  printf 'MM_VERSION=0.9.0\nMM_WEB_PORT=15174\n' > "$state/.env"
  : > log
  if echo y | sh launcher.sh update; then
    test "$scenario" = success
    grep -qx MM_VERSION=2.0.0 "$state/.env"
  else
    test "$scenario" != success
    grep -qx MM_VERSION=1.0.0 "$state/.env"
    grep -q 'rollback.yaml up -d --pull never' log
    test "$(grep -c 'image: modelmorphosis-rollback' "$state/restored.yaml")" = 5
  fi
  grep -qx MM_WEB_PORT=15174 "$state/.env"
  test ! -e "$state/rollback.yaml"
  test "$(grep -n ' stop$' log | cut -d: -f1)" -lt "$(grep -n ' pull$' log | cut -d: -f1)"
  echo "$scenario passed"
done
