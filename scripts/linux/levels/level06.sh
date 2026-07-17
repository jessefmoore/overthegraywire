#!/usr/bin/env bash
# LEVEL 06 -> 07 : Read the admin's shell history
# Teaches: hunt every readable .bash_history — admins type secrets into the
#          shell all the time. Lab 02, Module 6.3.

HIST="/home/n0ct0wl/.bash_history"
mkdir -p /home/n0ct0wl
cat > "$HIST" <<EOF
cd /var/backups
ls -la
systemctl restart recon-agent
# quick check on the next box before I hand it off
sshpass -p ${NEXT_PASS} ssh ${NEXT_USER}@localhost -p 2222 'uptime'
history -c
EOF
chmod 0644 "$HIST"
chmod 0755 /home/n0ct0wl

goal "GOAL: A careless admin left a shell history behind on this box. Hunt for
readable .bash_history files — one of them contains the command the admin used
to log into ${NEXT_USER}, password and all.

  find /home -name .bash_history 2>/dev/null
  grep -i sshpass /home/*/.bash_history 2>/dev/null

Skill: mining shell history for secrets (Lab 02, Module 6.3)."
