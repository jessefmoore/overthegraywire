#!/usr/bin/env bash
# LEVEL 03 -> 04 : Find a hidden listening service
# Teaches: ss -tulpn to enumerate listening ports, then nc to talk to one.
#          Lab 02, Module 3.1 (local listening services).

PORT=31337
run_bg "hidden service on :${PORT} (ss/nc level)" \
  python3 /opt/graywire/services/banner_service.py "$PORT" \
  "graywire4 secret ->" "$NEXT_PASS"

goal "GOAL: Something on this host is quietly LISTENING on a non-standard TCP
port. Enumerate the local listening sockets, find the odd port, then connect to
it to receive the password for ${NEXT_USER}.

  ss -tulpn                 # find the listening port + the process behind it
  nc localhost <port>       # talk to it and read what it sends back

Skill: local port/service enumeration with ss + nc (Lab 02, Module 3.1)."
