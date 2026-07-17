# ===========================================================================
# GrayWire — Windows track provisioner
# Runs once inside the dockur/windows guest (invoked by install.bat at first
# boot). Builds a Bandit-style wargame that teaches the Windows recon & blue-
# team skills from Grayhats Labs 03 (Internal Recon: Windows) and 04 (AD).
#
# Each level's password unlocks the next; you recover it with a real skill:
#   net localgroup administrators, Get-Service, Get-ScheduledTask,
#   registry Run keys, Get-LocalUser -Description, findstr.
# ===========================================================================
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $root 'lib\passwords.ps1')

# --- config -----------------------------------------------------------------
$cfg = @{ Seed = 'change-me-in-production'; MaxLevel = 6 }
$cfgFile = Join-Path $root 'graywire.config'
if (Test-Path $cfgFile) {
    Get-Content $cfgFile | Where-Object { $_ -match '=' } | ForEach-Object {
        $k,$v = $_.Split('=',2); $cfg[$k.Trim()] = $v.Trim()
    }
}
$Seed = [string]$cfg.Seed
$Max  = [int]$cfg.MaxLevel
$Base = 'C:\GrayWire'
New-Item -ItemType Directory -Force -Path $Base | Out-Null

function Log($m){ Write-Host "[graywire] $m" }
function Pw($i){ Get-GwPassword -Seed $Seed -Index $i }

# GrayWire uses simple, OverTheWire-style passwords (e.g. 'graywire0' and
# 32-char hex). Windows' default complexity/length policy would reject them,
# so relax the LOCAL password policy first. (Lab box — this is intentional.)
function Disable-PasswordPolicy {
    $cfg = Join-Path $env:TEMP 'gw_secpol.cfg'
    try {
        secedit /export /cfg $cfg /areas SECURITYPOLICY | Out-Null
        (Get-Content $cfg) `
            -replace 'PasswordComplexity\s*=\s*1', 'PasswordComplexity = 0' `
            -replace 'MinimumPasswordLength\s*=\s*\d+', 'MinimumPasswordLength = 0' |
            Set-Content $cfg
        secedit /configure /db "$env:windir\security\local.sdb" /cfg $cfg /areas SECURITYPOLICY | Out-Null
        Remove-Item $cfg -Force -ErrorAction SilentlyContinue
        Log 'Local password policy relaxed for lab passwords.'
    } catch {
        Log "WARN: could not relax password policy: $_"
    }
}
Disable-PasswordPolicy

# --- helpers ----------------------------------------------------------------
function New-GwUser($name,$pass) {
    $sec = ConvertTo-SecureString $pass -AsPlainText -Force
    if (Get-LocalUser -Name $name -ErrorAction SilentlyContinue) {
        Set-LocalUser -Name $name -Password $sec
    } else {
        New-LocalUser -Name $name -Password $sec -PasswordNeverExpires -AccountNeverExpires -UserMayNotChangePassword | Out-Null
    }
    # Every graywire user may log on via SSH (Users group is enough).
    Add-LocalGroupMember -Group 'Users' -Member $name -ErrorAction SilentlyContinue
    # Give each level a working directory + goal file it can read.
    $dir = Join-Path $Base $name
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    # Let the owning user read its own folder.
    icacls $dir /grant "${name}:(OI)(CI)RX" | Out-Null
    return $dir
}

function Set-Goal($name,$text) {
    $dir = Join-Path $Base $name
    Set-Content -Path (Join-Path $dir 'level-goal.txt') -Value $text -Encoding UTF8
}

Log "Building levels 0..$Max (seed fingerprint $((Get-FileHash -InputStream ([IO.MemoryStream][Text.Encoding]::UTF8.GetBytes($Seed)) -Algorithm SHA256).Hash.Substring(0,12)))"

# Create every account first.
$dirs = @{}
for ($n=0; $n -le $Max; $n++) { $dirs["graywire$n"] = New-GwUser "graywire$n" (Pw $n) }

# ---------------------------------------------------------------------------
# LEVEL 0 -> 1 : Orientation (read a file). Windows equivalent of Bandit L0.
# ---------------------------------------------------------------------------
Set-Content -Path (Join-Path $dirs['graywire0'] 'readme.txt') -Encoding UTF8 -Value @"
Welcome to the GrayWire WINDOWS track (PowerShell over SSH).

The password for graywire1 is:  $(Pw 1)

Log in as the next level from your Kali/host box:
    ssh graywire1@<windows-host> -p 2223

After this level the password is never handed to you — you'll dig it out with
a real Windows recon / blue-team skill. Read level-goal.txt every level.
"@
Set-Goal 'graywire0' @"
GOAL: Read C:\GrayWire\graywire0\readme.txt to get graywire1's password.
Skill: orientation & reading files (Get-Content / type).
"@

# ---------------------------------------------------------------------------
# LEVEL 1 -> 2 : Rogue local administrator  (Lab 03, Module 1.2)
# The Red Team added itself to Administrators; the secret is in its Description.
# ---------------------------------------------------------------------------
$rogue = 'n0ct0wl'
$rp = ConvertTo-SecureString ("Rg!" + (Pw 99)) -AsPlainText -Force
if (-not (Get-LocalUser -Name $rogue -ErrorAction SilentlyContinue)) {
    New-LocalUser -Name $rogue -Password $rp -PasswordNeverExpires -AccountNeverExpires | Out-Null
}
Set-LocalUser -Name $rogue -Description ("recovery-token:" + (Pw 2))
Add-LocalGroupMember -Group 'Administrators' -Member $rogue -ErrorAction SilentlyContinue
Set-Goal 'graywire1' @"
GOAL: An account was added to the local Administrators group that should not be
there. List the local admins, spot the rogue account, then read its Description
field — graywire2's password is stashed there.

  net localgroup administrators
  Get-LocalUser -Name <rogue> | Select-Object Name,Description

Skill: baseline local admins + read account metadata (Lab 03, Module 1.2).
"@

# ---------------------------------------------------------------------------
# LEVEL 2 -> 3 : Suspicious service  (Lab 03, Module 2.1)
# A service whose binary path (command line) leaks the next password.
# ---------------------------------------------------------------------------
$svcName = 'GrayReconAgent'
$svcBin  = 'C:\Windows\System32\cmd.exe /c rem auth-token=' + (Pw 3)
if (Get-Service -Name $svcName -ErrorAction SilentlyContinue) {
    sc.exe delete $svcName | Out-Null
}
New-Service -Name $svcName -BinaryPathName $svcBin -DisplayName 'Gray Recon Agent' `
    -Description 'Telemetry agent (planted).' -StartupType Manual | Out-Null
Set-Goal 'graywire2' @"
GOAL: A non-standard service was installed on this host. List the services,
find the odd one, and inspect the command line it runs from — graywire3's
password is embedded in the service's binary path.

  Get-Service | Where-Object {`$_.Status -ne 'Running'}
  Get-CimInstance Win32_Service | Where-Object Name -eq 'GrayReconAgent' | Select-Object Name,PathName

Skill: service baseline + inspect service binPath (Lab 03, Module 2.1).
"@

# ---------------------------------------------------------------------------
# LEVEL 3 -> 4 : Malicious scheduled task  (Lab 03, Module 2.2)
# The task's action arguments carry the secret.
# ---------------------------------------------------------------------------
$taskName = 'GrayUpdaterTask'
if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
}
$action  = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument ('/c rem beacon-key=' + (Pw 4))
$trigger = New-ScheduledTaskTrigger -AtStartup
Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger `
    -Description 'Auto-update helper (planted).' -User 'SYSTEM' -RunLevel Highest | Out-Null
Set-Goal 'graywire3' @"
GOAL: The Red Team created a scheduled task for persistence. Enumerate the
scheduled tasks, find the suspicious one, and read the ARGUMENTS of the action
it runs — graywire4's password is in there.

  Get-ScheduledTask | Where-Object {`$_.State -ne 'Disabled'}
  (Get-ScheduledTask -TaskName 'GrayUpdaterTask').Actions | Select-Object Execute,Arguments

Skill: scheduled-task persistence hunting (Lab 03, Module 2.2).
"@

# ---------------------------------------------------------------------------
# LEVEL 4 -> 5 : Registry Run-key persistence  (Lab 03, Module 2.3)
# ---------------------------------------------------------------------------
$runKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
New-ItemProperty -Path $runKey -Name 'GraySync' -PropertyType String -Force `
    -Value ('cmd.exe /c rem startup-token=' + (Pw 5)) | Out-Null
Set-Goal 'graywire4' @"
GOAL: Something is set to auto-run at logon via a registry Run key — a classic
persistence spot. Read the Run keys and find graywire5's password in the value
of the planted entry.

  Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
  Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

Skill: registry Run-key persistence hunting (Lab 03, Module 2.3).
"@

# ---------------------------------------------------------------------------
# LEVEL 5 -> 6 : Password in a user Description field  (Lab 04, Level-2 attack)
# The classic real-world finding: creds stashed in an account's Description.
# ---------------------------------------------------------------------------
$svcUser = 'svc-backup'
$sp = ConvertTo-SecureString ("Sv!" + (Pw 98)) -AsPlainText -Force
if (-not (Get-LocalUser -Name $svcUser -ErrorAction SilentlyContinue)) {
    New-LocalUser -Name $svcUser -Password $sp -PasswordNeverExpires -AccountNeverExpires | Out-Null
}
# NB: Windows caps local-user Description at 48 chars, so keep this short
# (prefix 14 + 32-hex password = 46).
Set-LocalUser -Name $svcUser -Description ('svc-backup pw=' + (Pw 6))
Set-Goal 'graywire5' @"
GOAL: Admins love stashing passwords in the Description field of accounts (this
is a real, common finding — see Lab 04's 'user description attack'). Enumerate
the local users and read their Descriptions to find graywire6's password.

  Get-LocalUser | Select-Object Name,Enabled,Description | Format-Table -Auto
  # On a Domain Controller you'd do the AD version:
  #   Get-ADUser -Filter * -Properties Description | Select Name,Description

Skill: credential hunting in account metadata (Lab 04, Level-2 attack).
"@

# ---------------------------------------------------------------------------
# LEVEL 6 -> DONE : Find secrets in files with findstr  (Lab 03, Module 6.1)
# ---------------------------------------------------------------------------
$stage = Join-Path $Base 'stage6'
New-Item -ItemType Directory -Force -Path $stage | Out-Null
1..6 | ForEach-Object { Set-Content (Join-Path $stage "notes$_.txt") "Nothing to see in file $_." }
Set-Content (Join-Path $stage 'handover.txt') @"
Ops handover notes.
Do not commit credentials to disk. (Yes, we know.)
password: grayhats{w1nd0ws_f1l3_hunt_c0mpl3t3}
"@
# Make the real 'final' file — congratulations for finishing the track.
Set-Content (Join-Path $dirs["graywire$Max"] 'CONGRATULATIONS.txt') @"
You cleared the GrayWire WINDOWS track — Labs 03 & 04 skills:
rogue-admin hunting, service/task/registry persistence, account-metadata creds,
and file secret hunting. That's the Windows defender's baseline->diff->hunt loop.

Baseline early. Diff often. All green, all the time.
"@
Set-Goal "graywire$Max" @"
GOAL (final): Secrets end up in files. Hunt the drive for them and read your
CONGRATULATIONS file. There's nothing after this — you've finished the track.

  findstr /S /I "password" C:\GrayWire\stage6\*.txt
  Get-Content C:\GrayWire\graywire$Max\CONGRATULATIONS.txt

Skill: file/content secret hunting with findstr (Lab 03, Module 6.1).
"@

Log 'GrayWire Windows levels built.'
