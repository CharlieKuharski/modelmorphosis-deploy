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
# Keep the exact images alive across replacement, even if a tag moves.
save_running() {
  printf 'services:\n' > rollback.tmp
  for service in trainer hermes api worker web; do
    id=$(compose "$current" ps -q "$service")
    image=$(docker inspect -f '{{.Image}}' "$id")
    pin="modelmorphosis-rollback/$service:previous"
    docker image tag "$image" "$pin"
    printf '  %s:\n    image: %s\n' "$service" "$pin" >> rollback.tmp
    if [ "$service" = web ]; then
      running=$(docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$id" | sed -n 's/^MM_VERSION=//p')
      printf '%s\n' "$running" | grep -Eq '^[0-9]+[.][0-9]+[.][0-9]+[-a-zA-Z0-9.]*$' || exit 1
    fi
  done
}
healthy() {
  addr=$(compose "$1" port web 8080) || return 1
  curl -fsS --max-time 10 "http://$addr/health/live" >/dev/null &&
    curl -fsS --max-time 10 "http://$addr/installed-version.json" | grep -Fq "\"version\":\"$1\""
}
restore() {
  old=$(cat rollback.version)
  compose "$old" -f rollback.yaml up -d --pull never --wait --wait-timeout 180 &&
    healthy "$old" || { echo 'Recovery incomplete. Start ModelMorphosis again to retry.' >&2; exit 1; }
  sed "s/^MM_VERSION=.*/MM_VERSION=$old/" .env > .env.new && mv .env.new .env
  mv rollback.yaml restored.yaml
  echo "Restored ModelMorphosis $old." >&2
}
if [ -f rollback.yaml ]; then restore; exit 0; fi
case ${1:-start} in
 update)
   save_running
   current=$running
   tag=$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/CharlieKuharski/modelmorphosis-deploy/releases/latest)
   next=${tag##*/v}
   printf '%s\n' "$next" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo 'No stable release available.'; exit 1; }
   [ "$next" != "$current" ] || { echo 'Already up to date.'; exit 0; }
   awk -v a="$next" -v b="$current" 'BEGIN {sub(/-.*/, "", b); split(a,x,"."); split(b,y,"."); for(i=1;i<=3;i++){if(x[i]+0>y[i]+0)exit 0;if(x[i]+0<y[i]+0)exit 1}}' || { echo 'Installed version is newer.'; exit 0; }
   if [ "$(uname)" = Darwin ]; then
     osascript -e 'display dialog "Stop ModelMorphosis and download the update? Running jobs may be interrupted." buttons {"Later","Restart"} default button "Later"' | grep -q 'button returned:Restart' || exit 0
   else
     printf 'Restart to update? Running jobs may be interrupted. [y/N] '; read -r answer; [ "$answer" = y ] || exit 0
   fi
   printf '%s\n' "$current" > rollback.version
   mv rollback.tmp rollback.yaml
   if compose "$current" stop && compose "$next" pull &&
      compose "$next" up -d --pull never --wait --wait-timeout 180 &&
      healthy "$next" &&
      sed "s/^MM_VERSION=.*/MM_VERSION=$next/" .env > .env.new &&
      mv .env.new .env; then
     mv rollback.yaml previous.yaml
     if [ -f restored.yaml ]; then mv restored.yaml restored.previous; fi
     exit 0
   fi
   restore
   echo 'Update failed. Previous version restored.' >&2
   exit 1
   ;;
 start)
   if [ -f restored.yaml ]; then compose "$current" -f restored.yaml up -d --pull never --wait --wait-timeout 180
   else compose "$current" up -d --wait --wait-timeout 180; fi;;
 *) exit 2;;
esac
case $(uname) in Darwin) open http://localhost:15174;; *) xdg-open http://localhost:15174;; esac
