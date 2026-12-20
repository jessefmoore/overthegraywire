# 🕹️ GrayWire — a Grayhats wargame in the spirit of OverTheWire

> Learn cybersecurity the way you learn a video game: **log in, look around, find the password to the next level, repeat.** GrayWire is modeled on [OverTheWire's *Bandit*](https://overthewire.org/wargames/bandit/) — but instead of teaching `ls`, `mv`, and `cat`, it teaches the **recon and blue-team skills from Grayhats Labs 01–04**.

<p align="center"><em>Baseline early. Diff often. All green, all the time.</em> 🛡️</p>

---

## 🎯 What is this?

GrayWire is a **self-hosted, Dockerized wargame** for brand-new cybersecurity students. It has two tracks:

| Track | You connect with | Teaches (from the Grayhats labs) | Hosted on |
|-------|------------------|-----------------------------------|-----------|
| 🐧 **Linux** | `ssh` → **bash** | **Lab 01** External Recon + **Lab 02** Internal Linux Recon | Docker (lightweight Debian container) |
| 🪟 **Windows** | `ssh` → **PowerShell** | **Lab 03** Windows Recon + **Lab 04** Active Directory | Docker + [`dockur/windows`](https://github.com/dockur/windows) (a real Windows VM) |

**The game loop (identical to Bandit):**
1. You start as `graywire0` (password `graywire0`).
2. Somewhere reachable by your current user is the **password for the next level**.
3. You find it using the **skill that level teaches** (e.g. `ss -tulpn`, `Get-ScheduledTask`).
4. You move up to `graywire1` (`su - graywire1` on Linux; a fresh `ssh` on Windows), and keep climbing.

Nothing here is "hacking" other students — every secret is reachable by *your* account. It's a **guided treasure hunt** where the map is a real defender's skillset.

---

## 🚀 Quick start (Linux track — works on any Docker host)

```bash
cd scripts/linux
GRAYWIRE_SEED="my-class-2026" ./build.sh up      # build + start the game
ssh graywire0@localhost -p 2222                   # password: graywire0
```

Once you're in, read your objective and go:
```bash
cat level-goal        # what this level wants you to do
cat readme            # level 0 hands you the first password
```

When you recover the next password, stay in the same session and switch users:
```bash
su - graywire1
```

**Instructor answer key** (never booting the container):
```bash
GRAYWIRE_SEED="my-class-2026" ./answer-key.sh
```

**Verify the whole game is solvable** (automated solver over real SSH):
```bash
GRAYWIRE_SEED="my-class-2026" ./test-solve.sh
```

> 🪟 The **Windows track** needs a host with `/dev/kvm` and ~8 GB free RAM. See **[docs/windows-track.md](docs/windows-track.md)**.
>
> 🧪 Have a **[Ludus](https://ludus.cloud)/Proxmox lab**? Deploy both tracks as real VMs (Debian + Windows Server 2022) with one config — the deploy even **solves the game as a self-test**. See **[scripts/ludus/README.md](scripts/ludus/README.md)**. *(Home users on a laptop should use the Docker path above instead.)*

---

## 🗺️ Level map

Each level = one real skill from the labs. Full walkthroughs (with spoiler-hidden solutions) are in the docs.

### 🐧 Linux track — [full walkthrough »](docs/linux-track.md)
| Lvl | Skill you learn | Lab source |
|-----|-----------------|------------|
| 0 → 1 | Read a file, get oriented | warm-up |
| 1 → 2 | **Baseline → diff** `/etc/passwd` to spot a rogue account | Lab 02 · M1 |
| 2 → 3 | Hunt a **process** leaking a secret on its command line (`ps aux`) | Lab 02 · M2 |
| 3 → 4 | Find a hidden **listening port** (`ss -tulpn`) and read it (`nc`) | Lab 02 · M3 |
| 4 → 5 | Dig **cron persistence** out of the scheduler | Lab 02 · M5 |
| 5 → 6 | Find a **backdoor SSH key** (`find / -name authorized_keys`) | Lab 02 · M1 |
| 6 → 7 | Mine a careless admin's **shell history** | Lab 02 · M6 |
| 7 → 8 | **`nmap -sV`** a service and read its banner | Lab 01 · M2 |
| 8 → 9 | Log into an **anonymous FTP** server and loot it | Lab 01 · M3 |
| 9 → 10 | **`grep` a webroot** for a committed secret | Lab 02 · M4 |

### 🪟 Windows track — [full walkthrough »](docs/windows-track.md)
| Lvl | Skill you learn | Lab source |
|-----|-----------------|------------|
| 0 → 1 | Read a file (PowerShell `Get-Content`) | warm-up |
| 1 → 2 | Spot a **rogue local admin** and read its metadata | Lab 03 · M1 |
| 2 → 3 | Inspect a suspicious **service's binary path** (`Get-Service`) | Lab 03 · M2 |
| 3 → 4 | Read a malicious **scheduled task's** arguments | Lab 03 · M2 |
| 4 → 5 | Find **registry Run-key** persistence | Lab 03 · M2 |
| 5 → 6 | Recover a password stashed in an **account Description** | Lab 04 · attack |
| 6 → ✅ | Hunt secrets in files with **`findstr`** | Lab 03 · M6 |

---

## 📚 Documentation

| Doc | What's in it |
|-----|--------------|
| **[docs/getting-started.md](docs/getting-started.md)** | First-timer setup, SSH basics, how the game works |
| **[docs/linux-track.md](docs/linux-track.md)** | Every Linux level: goal, hint, and spoiler-hidden solution |
| **[docs/windows-track.md](docs/windows-track.md)** | Every Windows level + how to launch `dockur/windows` |
| **[docs/instructor-guide.md](docs/instructor-guide.md)** | Build, host, reset, re-seed, add levels, troubleshoot |
| **[docs/level-index.md](docs/level-index.md)** | The full skill→lab mapping and design notes |

---

## 🧰 Repository layout

```
overthewire/
├── README.md                     ← you are here
├── docs/                         ← all the guides
└── scripts/
    ├── linux/                    ← Linux track (Docker sshd wargame)
    │   ├── Dockerfile  docker-compose.yml  entrypoint.sh
    │   ├── build.sh    answer-key.sh    test-solve.sh
    │   ├── lib/        (passwords.sh, helpers.sh)
    │   ├── levels/     (level00.sh … level09.sh — one file per level)
    │   └── services/   (banner_service.py — the listening/FTP/nmap targets)
    ├── windows/                  ← Windows track (dockur/windows, for home/laptops)
    │   ├── docker-compose.yml    answer-key.ps1
    │   └── oem/        (install.bat, provision.ps1, test-solve.ps1, lib/, config)
    └── ludus/                    ← deploy both tracks as real VMs on Ludus/Proxmox
        ├── graywire-range.yml    README.md
        └── roles/      (graywire_linux, graywire_windows — Ansible provision + self-test)
```

---

## ⚠️ Authorization & scope

GrayWire runs **entirely on infrastructure you control** (your own Docker host). Everything you do stays inside these containers/VMs. The recon tools you practice here (`nmap`, `nxc`, WPScan, …) are **loud and intrusive** — only ever point them at the lab, machines you own, or training platforms where you clicked "Start." When in doubt, **ask before you scan.**

---

> Built for the **Grayhats CCDC / PRCCDC prep course**. The labs it teaches live in [`../prccdc-labs`](../prccdc-labs). Have fun, and remember — the defender who baselined the box always wins. 🔎
