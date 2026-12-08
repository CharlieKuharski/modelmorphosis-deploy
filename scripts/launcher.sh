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
if [ ! -f .env ]; then cp "$bundle/compose.yaml" compose.yaml; cp "$bundle/version.env" .env; fi
current=$(sed -n 's/^MM_VERSION=//p' .env)
compose() { version=$1; shift; MM_VERSION="$version" docker compose -p modelmorphosis -f compose.yaml "$@"; }
case ${1:-start} in
 update)
   tag=$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/CharlieKuharski/modelmorphosis-deploy/releases/latest)
   next=${tag##*/v}
   printf '%s\n' "$next" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo 'No stable release available.'; exit 1; }
   [ "$next" != "$current" ] || { echo 'Already up to date.'; exit 0; }
   awk -v a="$next" -v b="$current" 'BEGIN {sub(/-.*/, "", b); split(a,x,"."); split(b,y,"."); for(i=1;i<=3;i++){if(x[i]+0>y[i]+0)exit 0;if(x[i]+0<y[i]+0)exit 1}}' || { echo 'Installed version is newer.'; exit 0; }
   compose "$next" pull
   if [ "$(uname)" = Darwin ]; then
     osascript -e 'display dialog "Images are ready. Restart ModelMorphosis now? Running jobs may be interrupted." buttons {"Later","Restart"} default button "Later"' | grep -q 'button returned:Restart' || exit 0
   else
     printf 'Restart to update? Running jobs may be interrupted. [y/N] '; read -r answer; [ "$answer" = y ] || exit 0
   fi
   if ! compose "$next" up -d --wait --wait-timeout 180; then compose "$current" up -d --wait; exit 1; fi
   sed "s/^MM_VERSION=.*/MM_VERSION=$next/" .env > .env.new && mv .env.new .env
   ;;
 start) compose "$current" up -d --wait --wait-timeout 180;;
 *) exit 2;;
esac
case $(uname) in Darwin) open http://localhost:15174;; *) xdg-open http://localhost:15174;; esac
