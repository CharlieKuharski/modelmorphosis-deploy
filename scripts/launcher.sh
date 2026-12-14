#!/bin/sh
set -eu
PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"
export PATH
bundle=$(cd "$(dirname "$0")" && pwd)
case $(uname) in
 Darwin) state="$HOME/Library/Application Support/ModelMorphosis";;
 *) state="${XDG_DATA_HOME:-$HOME/.local/share}/modelmorphosis/runtime";;
esac
mkdir -p "$state"
cd "$state"
if [ "${MM_LAUNCH_LOCK:-}" != held ]; then
  export MM_LAUNCH_LOCK=held
  if command -v flock >/dev/null; then exec flock -n -E 1 "$state/launcher.lock" "$bundle/launcher.sh" "$@"; fi
  exec /usr/bin/perl -MFcntl=:flock -e 'open my $lock, ">>", shift or die $!; flock($lock, LOCK_EX|LOCK_NB) or die "Launcher already active"; system @ARGV; exit($? == -1 || ($? & 127) ? 1 : $? >> 8)' "$state/launcher.lock" "$bundle/launcher.sh" "$@"
fi
[ "${1:-start}" = start ] || exit 2
if [ ! -f .env ]; then cp "$bundle/version.env" .env; fi
if ! grep -qs '^  updater:' compose.yaml; then
  next=$(sed -n 's/^MM_VERSION=//p' "$bundle/version.env")
  sed "s/^MM_VERSION=.*/MM_VERSION=$next/" .env > .env.new
  mv .env.new .env
fi
cp "$bundle/compose.yaml" compose.yaml
unset MM_VERSION
docker compose -p modelmorphosis -f compose.yaml up -d --wait --wait-timeout 180
case $(uname) in Darwin) open http://localhost:15174;; *) xdg-open http://localhost:15174;; esac
