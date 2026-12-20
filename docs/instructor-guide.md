# 🎓 GrayWire — Instructor & Operator Guide

Everything you need to **host, reset, customize, and extend** GrayWire for a class.

---

## 1. Concepts you should know first

- **Seed-driven passwords.** Every password is `sha256(SEED :: "graywire" :: N)` (first 32 hex), except level 0 which is always `graywire0`. Same seed → same game, forever. Both tracks use the **same algorithm**, so one seed drives both, and one answer key covers both.
- **Reproducible builds.** The game is built at container start (Linux) or first boot (Windows). Rebuilding with the same seed reproduces it exactly — a free "reset."
- **Self-contained.** No internet needed at play time (Linux). Everything a student needs to solve is inside the box.

---

## 2. Linux track — host it

```bash
cd scripts/linux

# Pick a class seed (KEEP IT SECRET). Then:
GRAYWIRE_SEED="pokepals-fall-2026" ./build.sh up

# Students connect:
#   ssh graywire0@<host> -p 2222     (password: graywire0)
```

`build.sh` subcommands:
| Command | Effect |
|---------|--------|
| `./build.sh up` | build image + start (default) |
| `./build.sh down` | stop & remove the container |
| `./build.sh reset` | rebuild from scratch (re-plant everything) |
| `./build.sh logs` | follow container logs |
| `./build.sh keys` | print the answer key for the current seed |

**Answer key** (no container needed):
```bash
GRAYWIRE_SEED="pokepals-fall-2026" ./answer-key.sh
```

**Verify the game is fully solvable** (automated solver drives real SSH through all 10 levels and checks each password against the key — run this after any edit):
```bash
GRAYWIRE_SEED="pokepals-fall-2026" ./test-solve.sh localhost 2222
# → ALL LEVELS SOLVED ✅
```

### Exposing it to a class
- The container publishes container port `22` on host port **`2222`**. Change the left side in `docker-compose.yml` (`"2222:22"`) to serve on another port.
- Put it behind your lab firewall/VPN. Students only need TCP to your chosen port.
- Per-team isolation: run multiple containers with different `--project` names and ports, each with its own seed.

---

## 3. Windows track — host it

Full launch steps live in **[windows-track.md](windows-track.md#launching-the-windows-track-instructor--self-host)**. Summary:

```bash
cd scripts/windows
$EDITOR oem/graywire.config        # set Seed=your-class-seed
docker compose up -d               # first boot installs Windows (~15-30 min)
# watch:  http://<host>:8006
# play:   ssh graywire0@<host> -p 2223
```

Requirements: `/dev/kvm`, ≥ 8 GB free RAM, ~64 GB disk. Set the instructor admin password with `WIN_ADMIN_PASSWORD` (env or `.env`).

In-guest self-check (as Administrator):
```powershell
powershell -ExecutionPolicy Bypass -File C:\OEM\test-solve.ps1 -Seed "your-class-seed"
```

---

## 4. Customize

### Change the passwords for a new cohort
Just change the seed. Nothing else.
```bash
GRAYWIRE_SEED="new-cohort" ./build.sh reset      # Linux
# Windows: edit oem/graywire.config, then: docker compose up -d --force-recreate
```

### Shorten / lengthen the Linux track
`GRAYWIRE_MAX_LEVEL` controls how many levels exist (default 10). Levels beyond the ones with a `levelNN.sh` script simply won't have planted content, so keep `MAX` ≤ the highest level file you have (currently `level09.sh` → max 10).

### Rebrand the greeting
Edit `scripts/linux/motd` (Linux banner) and the `readme.txt` heredoc in `scripts/windows/oem/provision.ps1`.

---

## 5. Add a new Linux level

Levels are self-contained scripts in `scripts/linux/levels/`. To add level 10 → 11:

1. Create `scripts/linux/levels/level10.sh`. It runs with these variables set:
   | Variable | Meaning |
   |----------|---------|
   | `$CUR_USER` / `$CUR_HOME` | the current level's user + home (`graywire10`) |
   | `$NEXT_USER` | the next level's username (`graywire11`) |
   | `$NEXT_PASS` | the password you must hide somewhere `graywire10` can reach |
   And these helpers: `plant_file <owner> <mode> <path> <content>`, `goal <text>`, `run_bg <desc> <cmd...>`.

2. Plant `$NEXT_PASS` using the skill you want to teach, and call `goal "..."` to describe the mission. Example skeleton:
   ```bash
   #!/usr/bin/env bash
   # LEVEL 10 -> 11 : <skill>  (Lab 0X, Module Y)
   plant_file "$CUR_USER" 0640 "${CUR_HOME}/clue" "$NEXT_PASS"
   goal "GOAL: ...
   Skill: ... (Lab 0X, Module Y)."
   ```

3. Bump `GRAYWIRE_MAX_LEVEL` to `11`, add a row to `answer-key.sh`'s `skills=(...)` array and a check to `test-solve.sh`, then `./build.sh reset` and `./test-solve.sh`.

> Design rule: the secret must be reachable **only** by the intended level's user (use `plant_file "$CUR_USER" 0640 ...` for file-based secrets), and solvable with a **single named skill** from the labs.

---

## 6. Optional: Active Directory extension

The Windows track uses **local** accounts/services so it boots fast and needs no domain. To teach the full **Lab 04** experience against real AD:

1. After first boot, promote the VM to a Domain Controller (Lab 04, Module 3) — or drop the Lab 04 automation gist into `oem/` and call it from `install.bat`.
2. Re-plant the level secrets as **domain** objects:
   - Level 1 → a rogue **Domain Admin** (`Add-ADGroupMember "Domain Admins"`), read via `Get-ADUser`.
   - Level 5 → a **domain** user's Description (`Set-ADUser -Description`), the real "user description attack."
   - Add a level: a malicious **SYSVOL logon script** (`\\<DC>\SYSVOL\<domain>\scripts`) — hunt it with `dir /s` + diff.
3. Students then attack it from Kali exactly like Lab 04 Level 3 (`nxc smb/ldap <DC> --users`).

This is intentionally left as an instructor extension because AD promotion adds ~10 min to boot and more RAM; the local-account version teaches the same detection skills with a much smaller footprint.

---

## 6b. Host it on Ludus/Proxmox (real VMs)

If you have a [Ludus](https://ludus.cloud) lab, you can deploy **both tracks as real VMs** (a Debian VM and a real Windows Server 2022 VM — no `dockur`/RAM limits) with the config and Ansible roles in **[`scripts/ludus/`](../scripts/ludus/README.md)**. The roles reuse the exact same level scripts as the Docker version and **solve the game as a self-test during deploy**, so a green deploy is your proof it works:

```bash
cd scripts/ludus
ludus ansible roles add -d roles/graywire_linux
ludus ansible roles add -d roles/graywire_windows
ludus range config set -f graywire-range.yml -r GRAYWIRE
ludus range deploy -r GRAYWIRE           # look for the two "✅" asserts in the log
```

Set the class seed in `graywire-range.yml` (`graywire_seed`). Home users on a laptop should prefer the Docker path (sections 2–3) instead. Full details: [scripts/ludus/README.md](../scripts/ludus/README.md).

> ⚠️ **SSH access is different here than in the Docker path.** There's no port-2222 mapping — each VM is a real host on the range's VLAN with sshd on the standard port **22**. Students connect with `ssh graywire0@<vm-ip>` (no `-p`) from the range's Kali box or over WireGuard, using the IP from `ludus range list -r GRAYWIRE`. If a VM shows no IP, it's powered off — `ludus range poweron -r GRAYWIRE` (or wait for DHCP after a fresh power-on).

---

## 7. Troubleshooting

| Symptom | Fix |
|---------|-----|
| `permission denied ... docker.sock` | Add your user to the `docker` group, or the wrapper falls back to `sudo docker` automatically. |
| Linux: a service level (port/FTP) seems dead | `docker logs graywire-linux` — the `[bg] started:` lines should list each service. `./build.sh reset` re-plants them. |
| Linux: cron level file is empty on first login | The job runs every minute; the entrypoint primes it once at boot. Wait 60 s or re-run `./build.sh reset`. |
| `test-solve.sh` fails a level | It prints `got` vs `want`. A mismatch usually means a level script changed — check that `levelNN.sh` and the corresponding `test-solve.sh` check agree. |
| Windows never finishes installing | Open `http://<host>:8006` and watch; ensure `/dev/kvm` exists and the host has ≥ 8 GB free RAM. |
| Windows: can't SSH on 2223 | Install runs `oem/install.bat` only after Setup completes. Give it 20–30 min, then check the web viewer that OpenSSH started. |

---

## 8. Security notes for operators

- GrayWire is a **teaching target**, not a hardened host. Run it on an **isolated lab network / VPN**, not the public internet.
- Passwords are intentionally recoverable — that's the game. Don't reuse a real seed anywhere sensitive.
- The Windows VM is a full OS: patch/rebuild it between events, and keep the instructor admin password private.

> Questions or improvements? The whole game is plain shell + PowerShell in `scripts/` — read it, fork it, and add your own levels.
