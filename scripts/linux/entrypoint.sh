#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — Linux track entrypoint
# Builds the whole game at container start from GRAYWIRE_SEED, then runs sshd.
# Re-running (docker restart) rebuilds it identically — a free "reset".
# ---------------------------------------------------------------------------
set -euo pipefail

SEED="${GRAYWIRE_SEED:-change-me-in-production}"
MAX="${GRAYWIRE_MAX_LEVEL:-10}"
LIB=/opt/graywire/lib
LEVELS=/opt/graywire/levels

# shellcheck source=/dev/null
source "${LIB}/passwords.sh"
# shellcheck source=/dev/null
source "${LIB}/helpers.sh"

echo "=============================================="
echo " GrayWire Linux track — building levels 0..${MAX}"
echo " Seed fingerprint: $(printf '%s' "$SEED" | sha256sum | cut -c1-12)"
echo "=============================================="

# 1) Create every account with its derived password.
for N in $(seq 0 "$MAX"); do
    make_user "graywire${N}" "$(gw_password "$SEED" "$N")"
done

# 2) Run each level's setup: level N plants the password for level N+1
#    somewhere reachable by graywireN, using the skill that level teaches.
for N in $(seq 0 "$((MAX - 1))"); do
    export LEVEL="$N"
    export CUR_USER="graywire${N}"
    export CUR_HOME="/home/graywire${N}"
    export NEXT_USER="graywire$((N + 1))"
    export NEXT_PASS="$(gw_password "$SEED" "$((N + 1))")"
    script="$(printf '%s/level%02d.sh' "$LEVELS" "$N")"
    if [ -f "$script" ]; then
        echo "--- level ${N}: $(basename "$script")"
        # shellcheck source=/dev/null
        source "$script"
    fi
done

# 3) Final level — victory lap.
export CUR_USER="graywire${MAX}" CUR_HOME="/home/graywire${MAX}"
plant_file "graywire${MAX}" 0644 "/home/graywire${MAX}/CONGRATULATIONS.txt" \
"You cleared the GrayWire Linux track — every skill from Grayhats Labs 01 & 02.

You baselined users, hunted processes and ports, dug persistence out of cron,
chased down SSH keys and shell history, and scanned + enumerated services just
like external recon. That is the whole defender's loop: baseline -> diff -> hunt.

Next stop: the WINDOWS track (Labs 03 & 04) — PowerShell over SSH.
See docs/windows-track.md to launch it.

  Baseline early. Diff often. All green, all the time."

# 4) Start cron (used by the persistence level) and hand off to sshd.
echo "--- starting cron"
cron || service cron start || true

echo "=============================================="
echo " GrayWire is UP. Log in with:"
echo "   ssh graywire0@<host> -p 2222      (password: graywire0)"
echo "=============================================="

exec /usr/sbin/sshd -D -e
