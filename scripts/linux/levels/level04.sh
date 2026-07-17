#!/usr/bin/env bash
# LEVEL 04 -> 05 : Persistence hunting via cron
# Teaches: sweep the cron directories, read what a scheduled job actually does,
#          and follow the trail to the data it touches. Lab 02, Module 5.1.

# The real secret is root-only; a scheduled job copies it out every minute.
plant_file "root" 0600 "/root/.next5" "$NEXT_PASS"

cat > /opt/backup.sh <<'EOF'
#!/bin/sh
# "Nightly backup" — really a beacon that stages a secret every minute.
cp /root/.next5 /var/backups/graywire.current
chmod 0644 /var/backups/graywire.current
EOF
chmod 0755 /opt/backup.sh

# A classic red-team cron entry: runs every minute as root.
cat > /etc/cron.d/graywire-backup <<'EOF'
# Installed by "the Red Team". Runs every minute, as root.
* * * * * root /opt/backup.sh
EOF
chmod 0644 /etc/cron.d/graywire-backup

# Prime the output so the first login doesn't have to wait a full minute.
/opt/backup.sh || true

goal "GOAL: A scheduled job runs on this box every minute. Sweep the cron
directories, read what the job does, and follow it to the file it stages —
that file holds the password for ${NEXT_USER}.

  cat /etc/crontab /etc/cron.d/* 2>/dev/null      # find the job
  cat /opt/backup.sh                               # read what it runs
  cat /var/backups/graywire.current                # the staged secret

Skill: persistence hunting in cron (Lab 02, Module 5.1)."
