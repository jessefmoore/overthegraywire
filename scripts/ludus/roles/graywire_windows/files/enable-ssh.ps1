# GrayWire (Windows track) — enable OpenSSH Server + PowerShell default shell.
# Shipped as a file and run with -File so Ansible's free-form arg splitter never
# has to tokenize this (inline multi-line PowerShell trips it on \' sequences).
$ErrorActionPreference = 'SilentlyContinue'

Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 | Out-Null
Set-Service -Name sshd -StartupType Automatic
Start-Service sshd

New-NetFirewallRule -Name 'GrayWire-SSH' -DisplayName 'GrayWire SSH (22)' `
    -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null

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
Restart-Service sshd
