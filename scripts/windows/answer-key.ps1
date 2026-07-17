# ---------------------------------------------------------------------------
# GrayWire — instructor answer key (Windows track)
# Prints every level's password for a given seed. Keep private.
#   pwsh ./answer-key.ps1 -Seed "myclass2026"
# NOTE: the Linux track's ./answer-key.sh with the SAME seed prints identical
#       passwords — you only need one.
# ---------------------------------------------------------------------------
param(
    [string]$Seed = 'change-me-in-production',
    [int]$MaxLevel = 6
)
. (Join-Path $PSScriptRoot 'oem\lib\passwords.ps1')

$skills = @(
 'entry point (password = graywire0)',
 'read a file (orientation)',
 'net localgroup administrators + Description',
 'Get-Service / service binPath',
 'Get-ScheduledTask action arguments',
 'registry Run key',
 'Get-LocalUser Description (Lab 04 attack)',
 'findstr file hunt (final)'
)

Write-Host "GrayWire Windows — answer key (seed: $Seed)"
Write-Host ('-' * 63)
'{0,-12} {1,-34} {2}' -f 'USER','PASSWORD','SKILL TAUGHT TO REACH IT'
Write-Host ('-' * 63)
for ($n=0; $n -le $MaxLevel; $n++) {
    '{0,-12} {1,-34} {2}' -f "graywire$n", (Get-GwPassword -Seed $Seed -Index $n), $skills[$n]
}
