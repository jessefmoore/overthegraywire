#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — instructor answer key (Linux track)
# Prints every level's password for a given seed WITHOUT booting the container.
# Keep this output private.
#   GRAYWIRE_SEED="myclass2026" ./answer-key.sh
# ---------------------------------------------------------------------------
set -euo pipefail
cd "$(dirname "$0")"
# shellcheck source=lib/passwords.sh
source lib/passwords.sh

SEED="${GRAYWIRE_SEED:-change-me-in-production}"
MAX="${GRAYWIRE_MAX_LEVEL:-10}"

echo "GrayWire Linux — answer key"
echo "seed: ${SEED}   (fingerprint $(printf '%s' "$SEED" | sha256sum | cut -c1-12))"
echo "---------------------------------------------------------------"
printf '%-12s %-34s %s\n' "USER" "PASSWORD" "SKILL TAUGHT TO REACH IT"
echo "---------------------------------------------------------------"
skills=(
 "entry point (password = graywire0)"
 "read a file (orientation)"
 "diff /etc/passwd vs baseline"
 "ps aux — process args"
 "ss -tulpn + nc — listening port"
 "cron persistence sweep"
 "find authorized_keys — backdoor SSH key"
 "mine .bash_history"
 "nmap -sV — service banner"
 "anonymous FTP"
 "grep the webroot"
)
for N in $(seq 0 "$MAX"); do
    printf '%-12s %-34s %s\n' "graywire${N}" "$(gw_password "$SEED" "$N")" "${skills[$N]:-final level}"
done
