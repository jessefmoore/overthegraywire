# GrayWire (Windows track) — enable OpenSSH Server + PowerShell default shell.
# Shipped as a file and run with -File so Ansible's free-form arg splitter never
# has to tokenize this (inline multi-line PowerShell trips it on \' sequences).
#
# IMPORTANT: this used to run with $ErrorActionPreference = 'SilentlyContinue'
# for the whole script, which meant a failed Add-WindowsCapability/Start-Service
# would be swallowed silently while Ansible still reported the task as
# "changed" (success) -- that's exactly how a GRAYWIRE deploy once went green
# with sshd never actually listening. Fail loudly instead: only the specific,
# genuinely-idempotent steps (e.g. a firewall rule that may already exist) get
# their own narrow try/catch; everything else propagates and stops the script
# with a non-zero exit so the Ansible task actually fails.
$ErrorActionPreference = 'Stop'

function Log($m) { Write-Host "[enable-ssh] $m" }

$capability = Get-WindowsCapability -Online -Name 'OpenSSH.Server~~~~0.0.1.0'
if ($capability.State -ne 'Installed') {
    # Add-WindowsCapability depends on the Windows Update service (wuauserv)
    # being startable -- Ludus/lab templates commonly disable it to avoid
    # background update noise, which makes this fail with the generic
    # ERROR_SERVICE_DISABLED text ("The service cannot be started, either
    # because it is disabled or because it has no enabled devices associated
    # with it."). Temporarily enable it so DISM can actually do the install.
    $wu = Get-Service -Name wuauserv
    $wuWasDisabled = ($wu.StartType -eq 'Disabled')
    if ($wuWasDisabled) {
        Log 'wuauserv (Windows Update) is disabled -- enabling it temporarily for DISM.'
        Set-Service -Name wuauserv -StartupType Manual
        Start-Service -Name wuauserv
    }

    Log 'Installing OpenSSH.Server capability...'
    $result = Add-WindowsCapability -Online -Name 'OpenSSH.Server~~~~0.0.1.0'
    if ($result.RestartNeeded) {
        Log 'WARNING: Windows reports a restart is needed for OpenSSH.Server to fully register.'
    }

    if ($wuWasDisabled) {
        Log 'Restoring wuauserv to disabled.'
        Stop-Service -Name wuauserv -ErrorAction SilentlyContinue
        Set-Service -Name wuauserv -StartupType Disabled
    }
} else {
    Log 'OpenSSH.Server capability already installed.'
}

Set-Service -Name sshd -StartupType Automatic
Restart-Service -Name sshd -Force

try {
    New-NetFirewallRule -Name 'GrayWire-SSH' -DisplayName 'GrayWire SSH (22)' `
        -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -ErrorAction Stop | Out-Null
    Log 'Firewall rule GrayWire-SSH created.'
} catch {
    if ($_.Exception.Message -match 'already exists') {
        Log 'Firewall rule GrayWire-SSH already exists -- enabling it.'
        Enable-NetFirewallRule -Name 'GrayWire-SSH'
    } else {
        throw
    }
}

# Land SSH sessions in PowerShell (not cmd).
New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell `
    -Value 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -PropertyType String -Force | Out-Null

# Login banner points students at their objective. Single quotes keep
# $env:USERNAME literal so it expands in the STUDENT's shell, not here.
$banner = 'Welcome to GrayWire (Windows track). Read your objective:  Get-Content C:\GrayWire\$env:USERNAME\level-goal.txt'
Set-Content -Path C:\ProgramData\ssh\gw-banner.txt -Value $banner
$cfg = Get-Content C:\ProgramData\ssh\sshd_config
if (-not ($cfg -match 'gw-banner')) {
    Add-Content C:\ProgramData\ssh\sshd_config 'Banner C:\ProgramData\ssh\gw-banner.txt'
}
Restart-Service -Name sshd -Force

# --- Verify, don't assume. This is the check that was missing: prove sshd is
# actually running and actually listening before telling Ansible this worked.
Start-Sleep -Seconds 2
$svc = Get-Service -Name sshd
if ($svc.Status -ne 'Running') {
    throw "sshd service is not running after setup (status: $($svc.Status))"
}
$listening = Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue
if (-not $listening) {
    throw 'Nothing is listening on TCP port 22 after sshd setup -- SSH will not be reachable.'
}
$rule = Get-NetFirewallRule -Name 'GrayWire-SSH' -ErrorAction SilentlyContinue
if (-not $rule -or $rule.Enabled -ne 'True') {
    throw 'GrayWire-SSH firewall rule is missing or disabled -- SSH will not be reachable from outside.'
}
Log "Verified: sshd is Running, listening on 22, firewall rule enabled."
