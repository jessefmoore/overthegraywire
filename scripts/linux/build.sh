#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — build & run the Linux track (convenience wrapper)
# ---------------------------------------------------------------------------
#   ./build.sh up      build the image and start the game (default)
#   ./build.sh down    stop and remove the container
#   ./build.sh reset   rebuild from scratch (fresh passwords if seed changed)
#   ./build.sh logs    follow the container logs
#   ./build.sh keys    print the instructor answer key for the current seed
# ---------------------------------------------------------------------------
set -euo pipefail
cd "$(dirname "$0")"

# Pick a docker invocation that works (rootless, group member, or sudo).
DOCKER="docker"
if ! docker ps >/dev/null 2>&1; then
    # -E preserves GRAYWIRE_SEED so Compose interpolates the right passwords.
    if sudo -n docker ps >/dev/null 2>&1; then DOCKER="sudo -E docker"; fi
fi
COMPOSE="${DOCKER} compose"

SEED="${GRAYWIRE_SEED:-change-me-in-production}"
export GRAYWIRE_SEED="$SEED"

case "${1:-up}" in
    up)    $COMPOSE up -d --build
           echo; echo "GrayWire Linux is up. Connect with:"
           echo "   ssh graywire0@localhost -p 2222   (password: graywire0)" ;;
    down)  $COMPOSE down ;;
    reset) $COMPOSE down; $COMPOSE up -d --build --force-recreate ;;
    logs)  $COMPOSE logs -f ;;
    keys)  GRAYWIRE_SEED="$SEED" ./answer-key.sh ;;
    *)     echo "usage: $0 {up|down|reset|logs|keys}"; exit 1 ;;
esac
