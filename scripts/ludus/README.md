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

## Optional hardening: isolate this range from other Ludus ranges

**Intentionally not baked into this repo's `graywire-range.yml`** — the octets below are specific to *one* Ludus install's range numbering, so shipping them as a committed default would be wrong (or could lock out legitimate access) for anyone else deploying this repo fresh on a different install where the octets differ. Treat this section as a recipe to adapt, not something to copy verbatim.

**Why you'd want this:** GRAYWIRE is an intentionally-vulnerable teaching box (planted rogue admins, backdoors, weak creds), and on a shared multi-tenant Ludus install it can otherwise reach every other range's VMs over the `10.x.0.0/16` fabric — not something you want a box full of planted backdoors doing.

On Ludus, the **second octet of a range's `10.x.0.0/16` address identifies the range itself** (e.g. `10.26.x.x` = range number 26). Each range's router auto-generates a catch-all egress rule from the `network:` block — found by running `sudo iptables -S` on the router VM:

```
-A LUDUS_USER_RULES -s 10.<RANGE_OCTET>.0.0/16 -d 10.<RANGE_OCTET>.0.0/16 -j ACCEPT   # intra-range (inter_vlan_default)
-A LUDUS_USER_RULES -s 10.<RANGE_OCTET>.0.0/16 ! -d 10.<RANGE_OCTET>.0.0/16 -j ACCEPT # "External Rule" — accepts EVERYTHING else
```

That second rule is a blanket accept for all egress out of the range — including to every *other* range's `10.x.0.0/16`, not just the internet. To restrict a range to only reach one specific other range (e.g. your dev/admin range, like a Kali box) and REJECT all others, insert two rules into `LUDUS_USER_RULES` at position `2` (so they land between the intra-range ACCEPT and the catch-all), run in this order:

```bash
# Run as root on <YOUR-RANGE>'s router VM, or via router.iptables_commands in
# the router: block of that range's config file (same file/field as the
# dev-access example already in graywire-range.yml).
#
# Replace <RANGE_OCTET> with the range you're hardening's own second octet,
# and <ALLOWED_OCTET> with the one other range's second octet you want to
# keep reachable (e.g. the second octet of wherever your Kali/dev box lives —
# it won't necessarily be the same octet on your install as it was on ours).

iptables -I LUDUS_USER_RULES 2 -s 10.<RANGE_OCTET>.0.0/16 -d 10.0.0.0/8 -j REJECT --reject-with icmp-port-unreachable -m comment --comment "block all other 10.x Ludus ranges"
iptables -I LUDUS_USER_RULES 2 -s 10.<RANGE_OCTET>.0.0/16 -d 10.<ALLOWED_OCTET>.0.0/16 -j ACCEPT -m comment --comment "allow range 10.<ALLOWED_OCTET>.0.0/16 only"
```

Order matters: running the REJECT line first and the ACCEPT line second leaves the final chain as intra-range ACCEPT → allowed-range ACCEPT → all-other-10.x REJECT → original external-ACCEPT catch-all (still handles non-`10.x` traffic like the internet, so this doesn't block internet-dependent provisioning steps). The intra-range ACCEPT rule stays at position 1 and is evaluated before the new REJECT, so the range can still reach itself even though its own `/16` technically falls inside `10.0.0.0/8`. Verified on a live deploy via `iptables -L LUDUS_USER_RULES -n -v`: the allowed-range rule and the REJECT rule each only incremented their own packet counters for the traffic they were meant to match, with intra-range and internet traffic unaffected.

To make it persistent across redeploys (instead of a manual router SSH step each time), add the same two lines to that range's `router.iptables_commands` list in its own `graywire-range.yml` — same `router:` field as the dev-access example, with your own octets substituted in.

This only blocks egress *from* the hardened range. It does not stop another range's router from allowing its own VMs to initiate connections *into* this one — that's governed by the other range's own `network:`/`router.iptables_commands` config, not this one's.

### Applying this across many routers at once

[`playbooks/isolate-ranges.yml`](playbooks/isolate-ranges.yml) automates the manual recipe above across every router in `playbooks/inventory.ini` (range octets 1–20 by default — bump the `[1:20]` in that file to cover more). It's idempotent (uses `ansible.builtin.iptables`, safe to re-run) and skips routers it can't reach instead of failing the whole run — each range's router independently decides whether your source IP/WireGuard peer is let in, so reachability varies per range and isn't something this playbook tries to fix.

```bash
cd playbooks
ansible-playbook isolate-ranges.yml -e allowed_octet=2              # the one range every other stays able to reach
ansible-playbook isolate-ranges.yml -e allowed_octet=2 --check --diff   # dry run first
ansible-playbook isolate-ranges.yml -e allowed_octet=2 --limit 10.3.10.254   # just one router
```

Check the `PLAY RECAP` for `ignored=` — that's how many routers were skipped as unreachable, not a failure.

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
