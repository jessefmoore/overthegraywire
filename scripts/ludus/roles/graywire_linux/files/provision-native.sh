#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — native provisioner (runs ON a real Debian VM, e.g. in Ludus)
# Same level logic as the container entrypoint, but:
#   * it does NOT exec sshd (the VM already runs sshd),
#   * it enables password auth so the graywireN accounts can log in,
#   * background services become persistent systemd units (helpers-native.sh).
# Idempotent: safe to re-run; a re-run rebuilds the game from the seed.
# ---------------------------------------------------------------------------
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SEED="${GRAYWIRE_SEED:-change-me-in-production}"
MAX="${GRAYWIRE_MAX_LEVEL:-10}"

# shellcheck source=/dev/null
source "${HERE}/lib/passwords.sh"
# shellcheck source=/dev/null
source "${HERE}/lib/helpers-native.sh"

echo "=== GrayWire native provision: levels 0..${MAX} (seed fp $(printf '%s' "$SEED" | sha256sum | cut -c1-12)) ==="

# The service/level scripts expect the payload at /opt/graywire (banner_service.py path).
mkdir -p /opt/graywire
cp -r "${HERE}/services" /opt/graywire/ 2>/dev/null || true
cp -r "${HERE}/levels"   /opt/graywire/ 2>/dev/null || true
cp -r "${HERE}/lib"      /opt/graywire/ 2>/dev/null || true
cp "${HERE}/motd" /etc/motd 2>/dev/null || true

# 1) Accounts
for N in $(seq 0 "$MAX"); do
    make_user "graywire${N}" "$(gw_password "$SEED" "$N")"
done

# 2) Levels (identical scripts to the container; sourced with per-level env)
for N in $(seq 0 "$((MAX - 1))"); do
    export LEVEL="$N"
    export CUR_USER="graywire${N}"
    export CUR_HOME="/home/graywire${N}"
    export NEXT_USER="graywire$((N + 1))"
    export NEXT_PASS; NEXT_PASS="$(gw_password "$SEED" "$((N + 1))")"
    script="$(printf '%s/levels/level%02d.sh' "$HERE" "$N")"
    if [ -f "$script" ]; then
        echo "--- level ${N}"
        # shellcheck source=/dev/null
        source "$script"
    fi
done

# 3) Final level congrats
export CUR_USER="graywire${MAX}" CUR_HOME="/home/graywire${MAX}"
plant_file "graywire${MAX}" 0644 "/home/graywire${MAX}/CONGRATULATIONS.txt" \
"You cleared the GrayWire Linux track — every skill from Grayhats Labs 01 & 02.
Baseline early. Diff often. All green, all the time."

# 4) Make the game playable: password auth on, cron running.
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
# Ludus/Debian may drop an override that disables passwords — neutralize it.
if ls /etc/ssh/sshd_config.d/*.conf >/dev/null 2>&1; then
    sed -i 's/^PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config.d/*.conf || true
fi
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || true
systemctl enable --now cron 2>/dev/null || true
# Prime the cron-staged secret so level 4 works immediately.
[ -x /opt/backup.sh ] && /opt/backup.sh || true

echo "=== GrayWire native provision complete ==="
