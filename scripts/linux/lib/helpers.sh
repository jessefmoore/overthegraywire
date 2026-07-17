#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — shared helpers for level setup scripts (Linux track)
# ---------------------------------------------------------------------------

# make_user <name> <password>  — create a login account with a home dir.
make_user() {
    local name="$1" pass="$2"
    if ! id "$name" >/dev/null 2>&1; then
        useradd -m -s /bin/bash "$name"
    fi
    echo "${name}:${pass}" | chpasswd
}

# plant_file <owner> <mode> <path> <content...>
# Writes a file, sets ownership + permissions. Parent dirs created as needed.
plant_file() {
    local owner="$1" mode="$2" path="$3"; shift 3
    mkdir -p "$(dirname "$path")"
    printf '%s\n' "$*" > "$path"
    chown "${owner}:${owner}" "$path" 2>/dev/null || true
    chmod "$mode" "$path"
}

# goal <text...>  — write the level's objective into the current user's home
# as ./level-goal (readable reminder, like Bandit's per-level notes).
goal() {
    local f="${CUR_HOME}/level-goal"
    printf '%s\n' "$*" > "$f"
    chown "${CUR_USER}:${CUR_USER}" "$f"
    chmod 0644 "$f"
}

# run_bg <description> <command...>  — launch a background service that will be
# reparented to PID 1 (sshd) once the entrypoint execs. Used for the listening
# service / cron-driven / ftp levels.
run_bg() {
    local desc="$1"; shift
    ( "$@" ) >/dev/null 2>&1 &
    echo "  [bg] started: ${desc} (pid $!)"
}
