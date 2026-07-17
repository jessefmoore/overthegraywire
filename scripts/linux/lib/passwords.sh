#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# GrayWire — deterministic password library (Linux track)
# ---------------------------------------------------------------------------
# Every level's password is derived from a single secret SEED so that:
#   * The same SEED always rebuilds the exact same game (reproducible resets).
#   * Instructors can print a full answer key without booting the container.
#
# Level 0 is the well-known entry point (like OverTheWire Bandit's bandit0):
#   user: graywire0   password: graywire0
#
# Every other level's password = sha256( SEED :: "graywire" :: N )  -> 32 hex
# ---------------------------------------------------------------------------

# gw_password <seed> <level-index>
gw_password() {
    local seed="$1" idx="$2"
    if [ "$idx" = "0" ]; then
        printf 'graywire0'
        return 0
    fi
    printf '%s' "${seed}::graywire::${idx}" | sha256sum | cut -c1-32
}
