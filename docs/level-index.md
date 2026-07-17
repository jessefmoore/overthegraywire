# 🗂️ GrayWire — Level Index & Design Notes

The complete map of **every level → the skill it teaches → where that skill comes from in the Grayhats labs.** Use this to plan a class, pick which levels to assign, or extend the game.

---

## 🐧 Linux track (Labs 01 & 02)

| Lvl | Mechanism the secret hides in | Skill / commands | Lab · Module | Level file |
|----:|-------------------------------|------------------|--------------|------------|
| 0→1 | file in home (`readme`) | orientation, `cat`/`ls` | warm-up | `levels/level00.sh` |
| 1→2 | rogue account added to `/etc/passwd` | **baseline → diff**, `diff /etc/passwd` | 02 · M1.1 | `levels/level01.sh` |
| 2→3 | secret on a process command line | `ps aux`, `grep` | 02 · M2.2 | `levels/level02.sh` |
| 3→4 | hidden TCP listener on `:31337` | `ss -tulpn`, `nc` | 02 · M3.1 | `levels/level03.sh` |
| 4→5 | cron job → staging script → file | cron sweep (`/etc/cron.d`) | 02 · M5.1 | `levels/level04.sh` |
| 5→6 | comment on a backdoor SSH key | `find / -name authorized_keys` | 02 · M1.2 | `levels/level05.sh` |
| 6→7 | admin's `.bash_history` | history mining, `grep` | 02 · M6.3 | `levels/level06.sh` |
| 7→8 | service banner on `:13337` | `nmap -sV` | 01 · M2 | `levels/level07.sh` |
| 8→9 | anonymous FTP file (`:2121`) | `nmap -sC`, `ftp` anon | 01 · M3.3 | `levels/level08.sh` |
| 9→10 | committed secret in webroot | `grep -r /var/www/html` | 02 · M4.2 | `levels/level09.sh` |

**Coverage of Lab 01 (External Recon):** host/service scanning (`nmap -sV`), service-specific enumeration (anonymous FTP). *Naabu / Gowitness / WPScan / NetExec are Lab-01 tools better practiced against the multi-host range described in the lab; GrayWire teaches the single-host fundamentals they build on.*

**Coverage of Lab 02 (Internal Recon: Linux):** baseline→diff of users (M1), SSH-key hunting (M1), process enumeration (M2), listening-port enumeration (M3), hosted content (M4), cron persistence hunting (M5), history mining (M6). *This is essentially the whole lab.*

---

## 🪟 Windows track (Labs 03 & 04)

| Lvl | Mechanism the secret hides in | Skill / commands | Lab · Module | Where it's built |
|----:|-------------------------------|------------------|--------------|------------------|
| 0→1 | file (`readme.txt`) | `Get-Content` | warm-up | `oem/provision.ps1` |
| 1→2 | rogue **local admin**'s Description | `net localgroup administrators`, `Get-LocalUser` | 03 · M1.2 | `oem/provision.ps1` |
| 2→3 | suspicious **service** binPath | `Get-Service`, `Win32_Service` | 03 · M2.1 | `oem/provision.ps1` |
| 3→4 | malicious **scheduled task** args | `Get-ScheduledTask` | 03 · M2.2 | `oem/provision.ps1` |
| 4→5 | **registry Run key** value | `Get-ItemProperty ...\Run` | 03 · M2.3 | `oem/provision.ps1` |
| 5→6 | password in an **account Description** | `Get-LocalUser -Description` | 04 · attack | `oem/provision.ps1` |
| 6→✅ | secret in files | `findstr /S /I` | 03 · M6.1 | `oem/provision.ps1` |

**Coverage of Lab 03 (Internal Recon: Windows):** host/admin baseline (M1), service + scheduled-task + registry persistence (M2), file/content secret hunting (M6). *Live-session eviction (`qwinsta`/`rwinsta`, M3), Sysmon+Chainsaw hunting (M5), and SYSVOL/GPO (M4) are best done interactively on the live VM and RDP — pointers in the lab.*

**Coverage of Lab 04 (Build an AD):** the signature **"password in a user Description"** attack (Level-2 of the lab's advanced challenge). Full domain build is the optional AD extension in the [instructor guide](instructor-guide.md#optional-active-directory-extension).

---

## 🔗 How this maps to the CTFd pack

The [CTFd Challenge Pack](../../prccdc-labs/CTFd-Challenges.md) scores the same skill categories. GrayWire is the **hands-on trainer**; CTFd is the **scored assessment**. Suggested flow:

1. Students clear the matching **GrayWire** levels (learn the skill in a guided way).
2. Then they solve the **CTFd** challenge in that category (prove it unaided, for points).

| GrayWire levels | CTFd category |
|-----------------|---------------|
| Linux 7–9 (`nmap`, FTP) | `01 · External Recon` |
| Linux 1–6, 9 | `02 · Linux Recon` |
| Windows 1–6 | `03 · Windows Recon` |
| Windows 5 (+ AD extension) | `04 · Build AD` |

---

## 🎛️ Design principles (if you extend it)

1. **One level, one named skill.** Every level should be solvable by a single technique a student can name and find in the labs.
2. **Reachable, not exploitable.** Secrets are *found*, never brute-forced or exploited. No level requires attacking another student.
3. **Deterministic & reproducible.** All content derives from the seed so instructors get a stable answer key and a one-command reset.
4. **Self-documenting.** Every level ships a `level-goal` that names the skill and usually shows the command — brand-new students are never truly stuck.
5. **Testable.** Every level has an automated check in `test-solve.sh` / `test-solve.ps1`. If you add a level, add its check.
