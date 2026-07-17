@echo off
:: ==========================================================================
:: GrayWire Windows track — first-boot installer
:: dockur/windows runs C:\OEM\install.bat automatically after Windows Setup.
:: We install OpenSSH Server, make PowerShell the default SSH shell, then run
:: provision.ps1 to build the wargame levels.
:: ==========================================================================
echo [GrayWire] First-boot provisioning starting...

:: 1) Install & enable the OpenSSH Server feature.
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0 -ErrorAction SilentlyContinue; ^
   Set-Service -Name sshd -StartupType Automatic; ^
   Start-Service sshd; ^
   New-NetFirewallRule -Name 'GrayWire-SSH' -DisplayName 'GrayWire SSH (22)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -ErrorAction SilentlyContinue"

:: 2) Make PowerShell the default shell for SSH sessions (students land in PS).
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -Value 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -PropertyType String -Force"

:: 3) Show every SSH user where their objective lives, on connect.
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$b='Welcome to GrayWire (Windows track). Read your objective:  Get-Content C:\GrayWire\$env:USERNAME\level-goal.txt'; ^
   Set-Content -Path C:\ProgramData\ssh\gw-banner.txt -Value $b; ^
   $c=Get-Content C:\ProgramData\ssh\sshd_config; ^
   if(-not ($c -match 'gw-banner')){ Add-Content C:\ProgramData\ssh\sshd_config 'Banner C:\ProgramData\ssh\gw-banner.txt' }; ^
   Restart-Service sshd -ErrorAction SilentlyContinue"

:: 4) Build the game.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0provision.ps1"

echo [GrayWire] Provisioning complete.
