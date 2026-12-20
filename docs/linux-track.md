# 🐧 GrayWire — Linux Track Walkthrough

Ten levels teaching the recon & blue-team skills from **Grayhats Lab 01 (External Recon)** and **Lab 02 (Internal Recon: Linux)**. Each level gives you a **Goal**, a **Hint**, and a **spoiler-hidden Solution**. Try the hint first!

- **Connect:** `ssh graywire0@<host> -p 2222` (level 0 password: `graywire0`) — on a Ludus deployment, drop `-p 2222` and use the VM's real IP instead (standard port 22).
- **Advancing levels:** once you're in, you stay in the same SSH session and `su - graywireN` to move up — no more SSH hops needed.
- **On every level:** `cat level-goal` shows your mission.
- Every tool you need (`ps`, `ss`, `nc`, `nmap`, `ftp`, `find`, `grep`) is already installed.

> The passwords shown in examples come from the demo seed `testseed`. Your class uses a different seed, so your passwords will differ — the **method** is identical.

---

## Level 0 → 1 · Get oriented (read a file)
**Skill:** navigating a shell and reading files. **Lab tie-in:** warm-up.

**Goal:** The password for `graywire1` is sitting in a file called `readme` in your home directory.

<details><summary>💡 Hint</summary>

You're already in your home directory when you log in. List what's there with `ls`, then print the file.
</details>

<details><summary>✅ Solution</summary>

```bash
ls -la
cat readme          # the password is printed right there
su - graywire1
```
</details>

---

## Level 1 → 2 · Baseline → diff the users
**Skill:** compare `/etc/passwd` to a known-good baseline to spot a rogue account — an attacker's #1 move. **Lab 02, Module 1.1.**

**Goal:** An account was added to this box *after* a clean baseline was taken. A copy of that baseline is in `~/passwd.baseline`. Find the new account and read the secret it left in its home directory.

<details><summary>💡 Hint</summary>

`diff` two files and it shows you only what changed. Compare your baseline to the live `/etc/passwd`. The extra line is the rogue user — go look in `/home/<that-user>/`.
</details>

<details><summary>✅ Solution</summary>

```bash
diff ~/passwd.baseline /etc/passwd
#  > n0ct0wl:x:1001:1001::/home/n0ct0wl:/bin/bash      <-- the new account
ls -la /home/n0ct0wl/.stash/
cat /home/n0ct0wl/.stash/next.txt
```
**Why it matters:** in competition you snapshot `/etc/passwd` early; a nightly `diff` reveals any account the Red Team adds, instantly.
</details>

---

## Level 2 → 3 · Hunt a process
**Skill:** `ps aux` — secrets passed on a command line are visible to *everyone* on the box. **Lab 02, Module 2.2.**

**Goal:** A background "recon-agent" is running, started with a secret on its command line. Read it.

<details><summary>💡 Hint</summary>

List all running processes with their full command lines, then filter for the agent. `grep` is your sieve.
</details>

<details><summary>✅ Solution</summary>

```bash
ps aux | grep -i recon-agent
# ... python3 -c ... --config /etc/recon-agent.conf --auth-token <PASSWORD>
```
Grab the value after `--auth-token`. **Lesson:** never pass credentials as CLI arguments — `ps` leaks them to any user.
</details>

---

## Level 3 → 4 · Find a hidden listening service
**Skill:** `ss -tulpn` to enumerate listening ports, `nc` to talk to one. **Lab 02, Module 3.1.**

**Goal:** Something is listening on a non-standard TCP port. Find it, connect, read what it sends.

<details><summary>💡 Hint</summary>

`ss -tulpn` lists every listening socket and the process behind it. Spot the odd high port, then connect to it with `nc localhost <port>`.
</details>

<details><summary>✅ Solution</summary>

```bash
ss -tulpn
# LISTEN ... 0.0.0.0:31337 ... python3
nc localhost 31337
# graywire4 secret -> <PASSWORD>
```
**Lesson:** baselining listening ports (`ss`) is how a blue-teamer notices a backdoor or C2 listener that shouldn't be there.
</details>

---

## Level 4 → 5 · Cron persistence
**Skill:** sweep the cron directories, read what a scheduled job does, follow the trail. **Lab 02, Module 5.1.**

**Goal:** A job runs every minute. Find it, read what it does, and recover the secret it stages.

<details><summary>💡 Hint</summary>

System cron jobs live in `/etc/crontab` and `/etc/cron.d/`. Read them. The job points at a script — read the script — the script writes to a file — read the file.
</details>

<details><summary>✅ Solution</summary>

```bash
cat /etc/crontab /etc/cron.d/* 2>/dev/null
#  * * * * * root /opt/backup.sh
cat /opt/backup.sh
#  cp /root/.next5 /var/backups/graywire.current
cat /var/backups/graywire.current      # <-- the staged secret
```
**Lesson:** a cron that runs every minute and touches files or calls out to the network is a classic beacon/persistence pattern. Sweep cron on *every* box you defend.
</details>

---

## Level 5 → 6 · Backdoor SSH key
**Skill:** `find / -name authorized_keys` — attackers drop a public key to log in without a password. **Lab 02, Module 1.2.**

**Goal:** A backdoor key was planted. Find every `authorized_keys` file; the next password hides in a key's trailing comment.

<details><summary>💡 Hint</summary>

`find` searches the whole filesystem by name. Send permission-denied noise to the void with `2>/dev/null`. Each line in an `authorized_keys` file ends with a *comment* — read it.
</details>

<details><summary>✅ Solution</summary>

```bash
find / -name authorized_keys 2>/dev/null
cat /home/n0ct0wl/.ssh/authorized_keys
# ssh-ed25519 AAAA... graywire6-recovery:<PASSWORD>
```
**Lesson:** on a box you defend, audit **every** user's `authorized_keys` — a rogue key survives password changes and reboots.
</details>

---

## Level 6 → 7 · Mine the shell history
**Skill:** hunt readable `.bash_history` files — admins type secrets into the shell constantly. **Lab 02, Module 6.3.**

**Goal:** A careless admin's shell history is readable and contains the command they used to log into the next level — password and all.

<details><summary>💡 Hint</summary>

Bash saves what you typed into `~/.bash_history`. Look in other users' home directories. `grep` for something password-shaped, like `sshpass`.
</details>

<details><summary>✅ Solution</summary>

```bash
find /home -name .bash_history 2>/dev/null
grep -i sshpass /home/*/.bash_history
# sshpass -p <PASSWORD> ssh graywire7@localhost 'uptime'
```
**Lesson:** `history` is a goldmine — for attackers *and* for you when auditing a compromised host.
</details>

---

## Level 7 → 8 · Scan a service with `nmap -sV`
**Skill:** `nmap -sV` service/version detection — the banner *is* the intel. **Lab 01, Module 2.**

**Goal:** A custom service runs on an unusual port. Scan localhost, identify it, and read its banner.

<details><summary>💡 Hint</summary>

`nmap -sV` probes open ports to identify the service and grab its banner. Scan all ports first (`-p-`) to find the odd one, then version-scan just it.
</details>

<details><summary>✅ Solution</summary>

```bash
nmap -sV -p- localhost           # discover the open port (13337)
nmap -sV -p13337 localhost       # read the banner
# 13337/tcp open  ...  220 graywire-relay ready token=<PASSWORD>
```
(You can also just `nc localhost 13337`, but the point is learning `nmap -sV`.) **Lesson:** version banners drive your CVE hunting in external recon.
</details>

---

## Level 8 → 9 · Anonymous FTP
**Skill:** detect and loot an anonymous-login FTP service — a classic easy win. **Lab 01, Module 3.3.**

**Goal:** This host runs FTP that allows **anonymous** login. Detect it, log in with no real credentials, and download the file with the next password.

<details><summary>💡 Hint</summary>

`nmap -sC -p2121 localhost` runs the default scripts, including one that literally tells you if anonymous login is allowed. Then `ftp localhost 2121`, user `anonymous`, blank password.
</details>

<details><summary>✅ Solution</summary>

```bash
nmap -sC -sV -p2121 localhost        # "Anonymous FTP login allowed"
ftp -inv localhost 2121
#   user anonymous anonymous
#   ls
#   get notice_to_staff.txt
#   bye
cat notice_to_staff.txt              # contains the next password
```
**Lesson:** misconfigured anonymous FTP/SMB leak configs, backups, and credentials with no exploit required.
</details>

---

## Level 9 → 10 · grep the webroot
**Skill:** a box hosting a website is hosting *data* — search it. **Lab 02, Module 4.2.**

**Goal:** This box hosts a website. A secret was committed into the webroot by mistake. Find it and recover the final password.

<details><summary>💡 Hint</summary>

Websites live under `/var/www/html`. `grep -r` searches every file in a directory tree. Search for something like `pass`.
</details>

<details><summary>✅ Solution</summary>

```bash
ls -la /var/www/html
grep -rin 'pass' /var/www/html 2>/dev/null
# .../uploads/db_config.inc.php.bak:  $DB_PASS = '<PASSWORD>';
su - graywire10
cat CONGRATULATIONS.txt          # 🏁 you finished the Linux track
```
**Lesson:** leftover `.bak` files and committed secrets in a webroot are among the most common real-world findings.
</details>

---

## 🏁 You finished the Linux track!

You practiced the entire Linux defender's loop: **baseline → diff → hunt** across users, processes, ports, cron, keys, history, and hosted content — plus external-recon scanning and service enumeration.

**Next:** the **[Windows track »](windows-track.md)** — the same game, in PowerShell, for Labs 03 & 04.

> Want to prove these skills for points? Map them to the **[CTFd Challenge Pack](../../prccdc-labs/CTFd-Challenges.md)** (categories `01 · External Recon` and `02 · Linux Recon`).
