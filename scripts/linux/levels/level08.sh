#!/usr/bin/env bash
# LEVEL 08 -> 09 : Anonymous FTP enumeration
# Teaches: spot an anonymous-login FTP service and pull files from it — a
#          classic "easy win" in external recon. Lab 01, Module 3.3.

FTPROOT=/srv/ftp
mkdir -p "$FTPROOT"
cat > "${FTPROOT}/notice_to_staff.txt" <<EOF
Reminder: rotate the graywire9 service account credential.
Current value: ${NEXT_PASS}
EOF
chmod -R 0755 "$FTPROOT"

# pyftpdlib's module runner serves the directory to the 'anonymous' user,
# read-only, on the chosen port.
run_bg "anonymous FTP on :2121 (Lab 01 M3.3)" \
  python3 -m pyftpdlib -p 2121 -d "$FTPROOT"

goal "GOAL: This host runs an FTP service that still allows ANONYMOUS login.
Detect it, log in with no real credentials, and download the file that holds
the password for ${NEXT_USER}.

  nmap -sC -sV -p2121 localhost          # 'Anonymous FTP login allowed'
  ftp localhost 2121                     # user: anonymous   password: (blank)
  ftp> ls ; get notice_to_staff.txt ; bye
  cat notice_to_staff.txt

Skill: anonymous FTP enumeration (Lab 01, Module 3.3)."
