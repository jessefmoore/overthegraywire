#!/usr/bin/env bash
# LEVEL 01 -> 02 : Baseline the users, then diff
# Teaches: cat /etc/passwd, compare to a known-good baseline to spot a rogue
#          account (the attacker's #1 move).  Lab 02, Module 1.1.

ROGUE="n0ct0wl"

# Create the rogue account the "Red Team" added after the baseline was taken.
if ! id "$ROGUE" >/dev/null 2>&1; then
    useradd -m -s /bin/bash "$ROGUE"
fi

# The secret lives in the rogue user's home — readable only by graywire1.
plant_file "$CUR_USER" 0640 "/home/${ROGUE}/.stash/next.txt" \
"Rogue operator ${ROGUE} stashed the next password here:
${NEXT_PASS}"
chmod 0755 "/home/${ROGUE}" "/home/${ROGUE}/.stash"

# Hand the student a clean "known-good" baseline of the accounts, taken BEFORE
# the rogue user existed, so the diff reveals exactly one new line.
grep -vE "^${ROGUE}:" /etc/passwd > "${CUR_HOME}/passwd.baseline"
chown "${CUR_USER}:${CUR_USER}" "${CUR_HOME}/passwd.baseline"
chmod 0644 "${CUR_HOME}/passwd.baseline"

goal "GOAL: An account was added to this box AFTER the baseline was taken.
A clean snapshot is in ~/passwd.baseline. Compare it to the live /etc/passwd,
find the new (rogue) account, and read the file it left in its home directory.

  diff ~/passwd.baseline /etc/passwd
  ls -la /home/<rogue>/.stash/     ; cat the secret

Skill: baseline -> diff of /etc/passwd (Lab 02, Module 1.1)."
