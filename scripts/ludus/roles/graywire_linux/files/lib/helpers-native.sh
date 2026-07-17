#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — NATIVE helpers (Ludus/bare-VM variant of lib/helpers.sh)
# Same interface as the container helpers, but run_bg installs a real systemd
# service so the game's listeners/agents survive reboots on a persistent VM.
# ---------------------------------------------------------------------------

make_user() {
    local name="$1" pass="$2"
    if ! id "$name" >/dev/null 2>&1; then
        useradd -m -s /bin/bash "$name"
    fi
    echo "${name}:${pass}" | chpasswd
}

plant_file() {
    local owner="$1" mode="$2" path="$3"; shift 3
    mkdir -p "$(dirname "$path")"
    printf '%s\n' "$*" > "$path"
    chown "${owner}:${owner}" "$path" 2>/dev/null || true
    chmod "$mode" "$path"
}

goal() {
    local f="${CUR_HOME}/level-goal"
    printf '%s\n' "$*" > "$f"
    chown "${CUR_USER}:${CUR_USER}" "$f"
    chmod 0644 "$f"
}

# run_bg <description> <command...>  — install + start a persistent systemd unit.
# The command (with all its quoting, including level02's nested python) is
# written verbatim to a launcher script and executed from there, so systemd's
# ExecStart parsing never mangles it.
run_bg() {
    local desc="$1"; shift
    local slug; slug="$(printf '%s' "$desc" | tr -cs 'a-zA-Z0-9' '-' | sed 's/^-//;s/-$//' | cut -c1-40)"
    local svcdir=/opt/graywire/svc
    local launcher="${svcdir}/${slug}.sh"
    mkdir -p "$svcdir"
    { printf '#!/bin/bash\nexec '; printf '%q ' "$@"; printf '\n'; } > "$launcher"
    chmod 0755 "$launcher"
    cat > "/etc/systemd/system/graywire-${slug}.service" <<EOF
[Unit]
Description=GrayWire service: ${desc}
After=network.target

[Service]
ExecStart=${launcher}
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF
    systemctl daemon-reload
    systemctl enable --now "graywire-${slug}.service" >/dev/null 2>&1
    echo "  [svc] graywire-${slug}.service  (${desc})"
}
