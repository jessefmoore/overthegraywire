#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — automated solver / smoke test (Linux track)
# Plays every level over real SSH the way a student would, and checks that the
# password it recovers matches the deterministic answer key. CI for the game.
#
#   GRAYWIRE_SEED="testseed" ./test-solve.sh [host] [port]
# ---------------------------------------------------------------------------
set -uo pipefail
cd "$(dirname "$0")"
source lib/passwords.sh

HOST="${1:-localhost}"
PORT="${2:-2222}"
SEED="${GRAYWIRE_SEED:-change-me-in-production}"
SSHOPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -p ${PORT}"

pass="graywire0"          # level 0 entry password
fails=0

# ssh_run <user> <password> <remote-command>
ssh_run() { sshpass -p "$2" ssh $SSHOPTS "${1}@${HOST}" "$3" 2>/dev/null; }

check() {  # check <level-index-solved> <recovered-pw>
    local idx="$1" got="$2"
    local want; want="$(gw_password "$SEED" "$idx")"
    if [ "$got" = "$want" ]; then
        printf '  ✅ graywire%-2s recovered password for graywire%s\n' "$((idx-1))" "$idx"
    else
        printf '  ❌ graywire%-2s FAILED: got [%s] want [%s]\n' "$((idx-1))" "$got" "$want"
        fails=$((fails+1))
    fi
    pass="$got"
}

echo "Solving GrayWire (seed fingerprint $(printf '%s' "$SEED" | sha256sum | cut -c1-12)) ..."

# L0 -> L1 : read the readme
got=$(ssh_run graywire0 "$pass" "grep -Eo '[0-9a-f]{32}' ~/readme | head -1")
check 1 "$got"

# L1 -> L2 : diff passwd baseline -> rogue user -> read stash
got=$(ssh_run graywire1 "$pass" "cat /home/n0ct0wl/.stash/next.txt | grep -Eo '[0-9a-f]{32}'")
check 2 "$got"

# L2 -> L3 : ps aux, read the auth-token arg
got=$(ssh_run graywire2 "$pass" "ps aux | grep -o 'auth-token [0-9a-f]\{32\}' | head -1 | awk '{print \$2}'")
check 3 "$got"

# L3 -> L4 : ss to find port, nc to read it
got=$(ssh_run graywire3 "$pass" "nc -w2 localhost 31337 | grep -Eo '[0-9a-f]{32}'")
check 4 "$got"

# L4 -> L5 : cron -> staged secret
got=$(ssh_run graywire4 "$pass" "cat /var/backups/graywire.current")
check 5 "$got"

# L5 -> L6 : find authorized_keys, read comment
got=$(ssh_run graywire5 "$pass" "grep -h graywire6-recovery /home/n0ct0wl/.ssh/authorized_keys | grep -Eo '[0-9a-f]{32}'")
check 6 "$got"

# L6 -> L7 : mine bash_history
got=$(ssh_run graywire6 "$pass" "grep sshpass /home/n0ct0wl/.bash_history | grep -Eo '[0-9a-f]{32}' | head -1")
check 7 "$got"

# L7 -> L8 : nmap -sV banner grab
got=$(ssh_run graywire7 "$pass" "nc -w2 localhost 13337 | grep -Eo 'token=[0-9a-f]{32}' | cut -d= -f2")
check 8 "$got"

# L8 -> L9 : anonymous FTP download
got=$(ssh_run graywire8 "$pass" "ftp -inv localhost 2121 >/dev/null 2>&1 <<'EOF'
user anonymous anonymous
get notice_to_staff.txt /tmp/gw8
bye
EOF
grep -Eo '[0-9a-f]{32}' /tmp/gw8 2>/dev/null")
check 9 "$got"

# L9 -> L10 : grep the webroot
got=$(ssh_run graywire9 "$pass" "grep -rhoE '[0-9a-f]{32}' /var/www/html | head -1")
check 10 "$got"

# Final: prove the last password logs in
if ssh_run graywire10 "$pass" "cat CONGRATULATIONS.txt >/dev/null && echo ok" | grep -q ok; then
    echo "  ✅ graywire10 login works — full track solvable end to end"
else
    echo "  ❌ graywire10 login FAILED"; fails=$((fails+1))
fi

echo "-----------------------------------------------------------"
if [ "$fails" -eq 0 ]; then echo "ALL LEVELS SOLVED ✅"; else echo "FAILURES: ${fails} ❌"; fi
exit "$fails"
