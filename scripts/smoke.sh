#!/bin/sh
# Exercise the extracted user bundle with a disposable local project and volumes.
set -eu
archive=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
scripts=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
cd "$tmp"
unzip -q "$archive"
export COMPOSE_PROJECT_NAME="mm-rehearsal-$(basename "$tmp" | tr -cd '[:alnum:]' | tr '[:upper:]' '[:lower:]')"
export MM_API_PORT=0 MM_WEB_PORT=0
unset COMPOSE_FILE MM_VERSION
trap 'docker compose down -v --remove-orphans; cd /; rm -rf "$tmp"' EXIT
start() { docker compose up --no-build --pull never -d --wait --wait-timeout 180; }
start
studio="http://$(docker compose port web 8080)"
curl -fsS "$studio/" | grep -q 'Project studio'
curl -fsS "$studio/modelmorphosis-avatar.png" -o avatar.png
test "$(od -An -tx1 -N8 avatar.png | tr -d ' ')" = 89504e470d0a1a0a
test "$(curl -fsS "$studio/installed-version.json" | python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])')" = "$(sed -n 's/^MM_VERSION=//p' .env)"
curl -fsS "$studio/health/live" | grep -q '"ok"'
docker compose exec -T api python - < "$scripts/check-install.py"
docker compose down
start
curl -fsS "http://$(docker compose port web 8080)/api/projects" | grep -q 'Release rehearsal'
echo 'Studio, API, worker invocation, Hermes, CPU trainer, and persistent project passed.'
