#!/usr/bin/env bash
# LEVEL 05 -> 06 : Hunt backdoor SSH keys
# Teaches: find / -name authorized_keys — an attacker's favourite persistence
#          is dropping a key so they log in without a password. Lab 02, Mod 1.2.

# A planted authorized_keys whose KEY COMMENT leaks the next password.
KEYDIR="/home/n0ct0wl/.ssh"
mkdir -p "$KEYDIR"
cat > "${KEYDIR}/authorized_keys" <<EOF
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINDECOYdecoyDECOYdecoyDECOYdecoyDECOY000001 janitor@old-backup
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB4ckd00rB4ckd00rB4ckd00rB4ckd00rB4ckd0002 graywire6-recovery:${NEXT_PASS}
EOF
chmod 0644 "${KEYDIR}/authorized_keys"
chmod 0755 "$KEYDIR" /home/n0ct0wl

goal "GOAL: The Red Team left a backdoor SSH key somewhere on this box. Find
every authorized_keys file, inspect the entries, and the password for
${NEXT_USER} is hiding in a key's trailing comment.

  find / -name authorized_keys 2>/dev/null
  cat <the file you found>          # look at the comment after the key blob

Skill: SSH key / authorized_keys hunting (Lab 02, Module 1.2)."
