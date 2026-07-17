#!/usr/bin/env bash
# LEVEL 07 -> 08 : Scan + grab a service banner with nmap
# Teaches: nmap -sV service/version detection — the banner IS the intel.
#          Lab 01, Module 2 (port & service scanning).

PORT=13337
run_bg "banner service on :${PORT} (nmap -sV level)" \
  python3 /opt/graywire/services/banner_service.py "$PORT" \
  "220 graywire-relay ready token=${NEXT_PASS}"

goal "GOAL: A custom service is running on this host on an unusual port. Scan
localhost, identify the service with version detection, and its BANNER contains
the password for ${NEXT_USER}.

  nmap -sV -p1-65535 localhost           # find the odd open port + its banner
  # (or narrow it once you spot it:)  nmap -sV -p13337 localhost

Skill: service/version scanning with nmap -sV (Lab 01, Module 2)."
