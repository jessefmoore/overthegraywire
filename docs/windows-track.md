# 🪟 GrayWire — Windows Track Walkthrough

Seven levels teaching **Grayhats Lab 03 (Internal Recon: Windows)** and **Lab 04 (Active Directory)**, played over **SSH into PowerShell**. The Windows host is a real **Windows Server 2022 VM** deployed via [Ludus](https://ludus.cloud)/Proxmox — see [scripts/ludus/README.md](../scripts/ludus/README.md) for how to stand it up.

---

## ⚙️ Launching the Windows track (instructor / self-host)

Launch and provisioning steps live in **[scripts/ludus/README.md](../scripts/ludus/README.md)** — deploy the `GRAYWIRE` range and the Windows VM provisions and self-tests itself.

### Connect
```bash
ssh graywire0@<vm-ip>                # password: graywire0 — standard port 22, no -p flag, lands in PowerShell
```
Find `<vm-ip>` with `ludus range list -r GRAYWIRE`, and connect from the range's Kali box or over WireGuard.

On every level, read your mission:
```powershell
Get-Content C:\GrayWire\$env:USERNAME\level-goal.txt
```

### Instructor tools
```bash
# Answer key (same seed as the range config → same passwords as Windows):
cd scripts/linux && GRAYWIRE_SEED="your-class-seed" ./answer-key.sh
```
```powershell
# In-guest self-check (run as Administrator inside the VM):
powershell -ExecutionPolicy Bypass -File C:\OEM\test-solve.ps1 -Seed "your-class-seed"
```

---

## The levels

> Example values use the demo seed. Your class seed produces different passwords; the **method** is what matters.

### Level 0 → 1 · Read a file
**Skill:** PowerShell basics. **Warm-up.**

**Goal:** `graywire1`'s password is in `C:\GrayWire\graywire0\readme.txt`.

<details><summary>✅ Solution</summary>

```powershell
Get-Content C:\GrayWire\graywire0\readme.txt
ssh graywire1@<vm-ip>
```
</details>

---

### Level 1 → 2 · Rogue local administrator
**Skill:** baseline local admins, read account metadata. **Lab 03, Module 1.2.**

**Goal:** An account was added to **Administrators** that shouldn't be there. Find it and read its **Description** field.

<details><summary>💡 Hint</summary>

`net localgroup administrators` lists admins. The odd one out isn't `Administrator`. Then read that user's Description with `Get-LocalUser`.
</details>

<details><summary>✅ Solution</summary>

```powershell
net localgroup administrators          # spot 'n0ct0wl'
Get-LocalUser -Name n0ct0wl | Select-Object Name,Description
#  Description : recovery-token:<PASSWORD>
```
**Lesson:** attackers add themselves to local Administrators constantly — any unfamiliar member is a major red flag.
</details>

---

### Level 2 → 3 · Suspicious service
**Skill:** service baseline + inspect the service's binary path. **Lab 03, Module 2.1.**

**Goal:** A non-standard service was installed. Find it and read the command line (binary path) it runs.

<details><summary>💡 Hint</summary>

`Get-Service` lists services; the planted one is named oddly and isn't running. The juicy detail is the **PathName** — get it from `Win32_Service`.
</details>

<details><summary>✅ Solution</summary>

```powershell
Get-Service | Where-Object {$_.Status -ne 'Running'}
Get-CimInstance Win32_Service | Where-Object Name -eq 'GrayReconAgent' | Select-Object Name,PathName
#  PathName : C:\Windows\System32\cmd.exe /c rem auth-token=<PASSWORD>
```
**Lesson:** malware often installs as a service for persistence; the binPath frequently reveals what it really does.
</details>

---

### Level 3 → 4 · Malicious scheduled task
**Skill:** scheduled-task persistence hunting. **Lab 03, Module 2.2.**

**Goal:** A scheduled task was created for persistence. Read the **arguments** of the action it runs.

<details><summary>💡 Hint</summary>

`Get-ScheduledTask` lists tasks. Dig into the suspicious one's `.Actions` to see exactly what command + arguments it runs.
</details>

<details><summary>✅ Solution</summary>

```powershell
Get-ScheduledTask | Where-Object {$_.State -ne 'Disabled'}
(Get-ScheduledTask -TaskName 'GrayUpdaterTask').Actions | Select-Object Execute,Arguments
#  Arguments : /c rem beacon-key=<PASSWORD>
```
**Lesson:** scheduled tasks are a top Windows persistence spot — always inspect the *action*, not just the name.
</details>

---

### Level 4 → 5 · Registry Run-key persistence
**Skill:** hunt the registry Run keys. **Lab 03, Module 2.3.**

**Goal:** Something auto-runs at logon via a registry **Run** key. Read the planted value.

<details><summary>💡 Hint</summary>

The classic autostart locations are `HKLM:` and `HKCU:` `...\CurrentVersion\Run`. Read the properties of that key.
</details>

<details><summary>✅ Solution</summary>

```powershell
Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
#  GraySync : cmd.exe /c rem startup-token=<PASSWORD>
```
**Lesson:** Run keys are one of the oldest, most common persistence mechanisms — baseline them and diff.
</details>

---

### Level 5 → 6 · Password in an account Description
**Skill:** credential hunting in account metadata. **Lab 04, "user description attack."**

**Goal:** Admins stash passwords in the **Description** field of accounts (a real, common finding). Enumerate local users and read their Descriptions.

<details><summary>💡 Hint</summary>

`Get-LocalUser | Select Name,Description` shows them all at once. Look for a service account with something password-shaped in its Description.
</details>

<details><summary>✅ Solution</summary>

```powershell
Get-LocalUser | Select-Object Name,Enabled,Description | Format-Table -Auto
#  svc-backup ... svc-backup pw=<PASSWORD>
```
On a **Domain Controller** the AD version is:
```powershell
Get-ADUser -Filter * -Properties Description | Select Name,Description
```
**Lesson:** this exact misconfiguration (password in a user's Description) is a staple real-world and CCDC finding — see Lab 04's walkthrough.
</details>

---

### Level 6 → ✅ · Hunt secrets in files with `findstr`
**Skill:** file/content secret hunting. **Lab 03, Module 6.1.**

**Goal:** Secrets end up in files. Hunt the drive and read your CONGRATULATIONS file.

<details><summary>💡 Hint</summary>

`findstr /S /I "password" <path>` searches recursively (`/S`), case-insensitively (`/I`).
</details>

<details><summary>✅ Solution</summary>

```powershell
findstr /S /I "password" C:\GrayWire\stage6\*.txt
Get-Content C:\GrayWire\graywire6\CONGRATULATIONS.txt      # 🏁
```
**Lesson:** on Day of Competition you sweep shares and disks for credentials before the Red Team does — `findstr`, then Snaffler for scale.
</details>

---

## 🏁 You finished the Windows track!

You practiced the Windows defender's loop — hunting rogue admins, and service / scheduled-task / registry / Run-key persistence, plus credential-in-metadata and file secret hunting. These are exactly the Lab 03 & 04 skills that win the Windows side of CCDC.

> **Optional extension — full Active Directory:** promote the VM to a Domain Controller (Lab 04) and re-plant levels 1–6 as **domain** objects (`Get-ADUser`, GPO logon scripts, SYSVOL). See [instructor-guide.md](instructor-guide.md#optional-active-directory-extension).
