# 🧪 GrayWire on Ludus

Deploy GrayWire as a self-contained **[Ludus](https://ludus.cloud)** range: one **Debian** VM (Linux track, Labs 01–02) and one **real Windows Server 2022** VM (Windows track, Labs 03–04). Each VM is provisioned by an Ansible role that also **solves the game as a self-test during deploy** — so a green deployment is proof the wargame works.

> 🏠 **Running the Linux track at home on a low-resource laptop instead?** Use the Docker path in [`../linux/`](../linux) — no Ludus needed. The Windows track requires this Ludus path; there is no Docker/`dockur` option for Windows.

---

> ✅ **Verified deployment.** This was deployed to range **`GRAYWIRE`** (net `10.26.10.x`): the Debian VM's solver cleared **all 10 Linux levels over real SSH** (`ALL LEVELS SOLVED ✅`) and the Windows Server 2022 VM verified **all 7 levels** (`ALL WINDOWS LEVELS OK`) — both as in-deploy self-tests, range state `SUCCESS`.

## What gets built

| VM | Template | Track | Role | Self-test on deploy |
|----|----------|-------|------|---------------------|
| `<range>-graywire-linux` | `debian-12-x64-server` | Linux (Labs 01–02), 10 levels | `graywire_linux` | solves all 10 levels over real SSH |
| `<range>-graywire-windows` | `win2022-server-x64` | Windows (Labs 03–04), 7 levels | `graywire_windows` | verifies every planted secret |

The `graywire_linux` role reuses the **exact same** level scripts as the Docker Linux track (`files/` is a copy of `scripts/linux`), so there's one source of truth. The `graywire_windows` role's files are the only copy of the Windows wargame — it has no Docker counterpart.

---

## Deploy it (Ludus CLI)

```bash
# 1. Install the two roles (from this directory)
ludus ansible roles add -d roles/graywire_linux
ludus ansible roles add -d roles/graywire_windows

# 2. Create a range and give it the config
ludus range create -n GRAYWIRE -r GRAYWIRE            # or use an existing range
ludus range config set -f graywire-range.yml -r GRAYWIRE

# 3. Deploy the whole range (creates both VMs, provisions + self-tests them)
ludus range deploy -r GRAYWIRE

# 4. Watch it
ludus range logs -r GRAYWIRE -f
```

> ⚠️ Use a **plain `deploy` (no `--limit`) the first time** — the VMs don't exist in the
> inventory yet, so `--limit "...graywire-linux"` fails with *"no hosts to target."*
> `--limit "localhost,GRAYWIRE-graywire-windows"` is only useful on a **re-deploy** (e.g. after
> tweaking the Windows role) once the VMs already exist. The Windows VM's first boot is the slow
> part (~15–25 min); the Linux VM finishes and prints its `✅` well before Windows does.

A successful deploy ends with these asserts passing in the log:
```
GrayWire Linux: all 10 levels solved end-to-end. ✅
GrayWire Windows: all levels planted & verified. ✅
```

> This repo was actually deployed via the **Ludus HTTP API / MCP** (same operations under the hood: `InstallRoleTar`, `createRange`, `putConfig`, `deployRange`, `getLogs`).

---

## Play it

Find the VM IPs (`ludus range list -r GRAYWIRE`), then from the range's Kali box or over WireGuard:

```bash
ssh graywire0@<linux-ip>       # password: graywire0  -> bash    (Linux track)
ssh graywire0@<windows-ip>     # password: graywire0  -> PowerShell (Windows track)
```

> ⚠️ **No `-p 2222` here.** That's a Docker-only convention (`docker-compose.yml` maps container port 22 → host port 2222). On Ludus each VM is a real host with sshd on the standard port 22 — use its VM IP, no `-p` flag. If `ludus range list` shows no IP for a VM, it's powered off (e.g. after a Proxmox host reboot) — `ludus range poweron -r GRAYWIRE` and wait for DHCP.

Walkthroughs: [../../docs/linux-track.md](../../docs/linux-track.md) · [../../docs/windows-track.md](../../docs/windows-track.md).

### Direct (non-WireGuard) access for a dev/admin box

A box that isn't a WireGuard peer (e.g. a dev/admin Kali host reachable from the router's WAN side) needs an explicit firewall rule on the range's router. `network.rules` only covers inter-VLAN traffic, but Ludus's `router.iptables_commands` accepts arbitrary iptables commands run after the standard firewall is configured — see `router:` in [`graywire-range.yml`](graywire-range.yml). Being in the declarative config, it's reapplied on every `ludus range deploy`, including after a router VM recreation.

**Answer key** (same seed as the config → same passwords):
```bash
cd ../linux && GRAYWIRE_SEED="pokepals-ludus-2026" ./answer-key.sh
```

---

## Configuration

Edit `graywire-range.yml`:
- **`graywire_seed`** — change per class; drives every password. (Keep it in sync between the two VMs so both tracks share one answer key.)
- **`graywire_max_level`** (Linux, default 10) / **`graywire_windows_max_level`** (default 6).
- VM sizing (`ram_gb`, `cpus`), `vlan`, `ip_last_octet`.
- Set `graywire_selftest: false` in `role_vars` to skip the in-deploy solver (not recommended — it's your proof).

---

## How the self-test works (proof-of-correctness)

The Ansible roles don't just *place* the game — they **play** it:

- **Linux** (`roles/graywire_linux/tasks/main.yml`): after provisioning, runs `test-solve.sh localhost 22`, which SSHes through all 10 levels as a student would (`ps`, `ss`+`nc`, cron, `find`, `nmap`, anonymous FTP, `grep`, …) and checks each recovered password against the deterministic answer key. An `assert` fails the deploy unless it prints `ALL LEVELS SOLVED`.
- **Windows** (`roles/graywire_windows/tasks/main.yml`): runs `test-solve.ps1`, which reads back each planted secret (rogue-admin Description, service binPath, scheduled-task args, Run key, account Description) and checks it against the key. An `assert` fails the deploy unless it prints `ALL WINDOWS LEVELS OK`.

So you never have to manually verify — **if the deploy is green, every level is solvable.**
