#!/usr/bin/env bash
# LEVEL 00 -> 01 : Orientation (the game loop)
# Teaches: how GrayWire works — read files, find the next password, su onward.
# Lab tie-in: none yet; this is your "readme" warm-up (Bandit level 0 style).

plant_file "$CUR_USER" 0640 "${CUR_HOME}/readme" \
"Welcome to GrayWire.

The password for the next level (${NEXT_USER}) is right here:

    ${NEXT_PASS}

Now switch to the next level and keep going:

    su - ${NEXT_USER}

From now on the password will NOT be handed to you — you'll use a real
recon or blue-team skill to uncover it. Read ./level-goal on every level."

goal "GOAL: Read the file ./readme in your home directory to get the password
for ${NEXT_USER}, then: su - ${NEXT_USER}
Skill: orientation & reading files (cat / less)."
