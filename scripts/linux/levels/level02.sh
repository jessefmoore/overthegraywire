#!/usr/bin/env bash
# LEVEL 02 -> 03 : Hunt a running process
# Teaches: ps aux — a secret passed on a process command line is visible to
#          everyone. Attackers leak creds this way constantly. Lab 02, Mod 2.2.

# A long-running "recon agent" whose command line leaks the next password.
# python3 -c keeps the extra argv entries without erroring, and ps shows them.
run_bg "recon-agent (process-args level)" \
  su -s /bin/bash "$CUR_USER" -c \
  "exec python3 -c 'import time
while True: time.sleep(3600)' --config /etc/recon-agent.conf --auth-token ${NEXT_PASS}"

goal "GOAL: A background 'recon-agent' process is running on this box, and it
was started with a secret on its COMMAND LINE. List running processes and read
the arguments to recover the password for ${NEXT_USER}.

  ps aux | grep -i recon-agent
  ps aux | grep -i auth-token

Skill: process enumeration with ps (Lab 02, Module 2.2)."
